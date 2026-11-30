begin;
select plan(40);

-- Wetter und Karten behind its switch (ADR-024, issue #352),
-- migrations/20261130116000_module_services.sql: on, nothing changes; off, the household's
-- devices read nothing of the module, every write is refused with WW-MOD-001, the door of the
-- Edge Functions refuses and the service role gets no key; another household is untouched; on
-- again, everything is back; a household is deleted with the module off. Start from an empty
-- system, whatever the database already holds (all rolled back).
delete from app.household;
delete from app.setup_token;
insert into app.setup_token (token_hash) values (encode(extensions.digest('dev-setup', 'sha256'), 'hex'));

create temp table ids (name text primary key, id uuid);
grant all on ids to public;
create temp table devs (name text primary key, usr uuid, dev uuid, hh uuid, cls text);
grant all on devs to public;

create function pg_temp.id(p_name text) returns uuid language sql as $$
  select id from ids where name = p_name
$$;

-- Switches to the device's Auth user, as PostgREST would with its JWT.
create function pg_temp.act_as_dev(p_name text) returns void language plpgsql as $$
declare d devs;
begin
  select * into d from devs where name = p_name;
  perform set_config('request.jwt.claims', jsonb_build_object('sub', d.usr, 'role', 'authenticated',
    'household_id', d.hh, 'device_id', d.dev, 'device_class', d.cls)::text, true);
  perform set_config('role', 'authenticated', true);
end $$;

-- The Edge Functions' identity: the service role, with its JWT claims.
create function pg_temp.as_service() returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', '{"role":"service_role"}', true);
  perform set_config('role', 'service_role', true);
end $$;

-- The owner, as a job or the household purge runs.
create function pg_temp.owner() returns void language plpgsql as $$
begin
  perform set_config('role', 'postgres', true);
  perform set_config('request.jwt.claims', '', true);
end $$;

-- The hint of the error a statement raises, or 'no error'.
create function pg_temp.error_hint(p_sql text) returns text language plpgsql as $$
declare v_hint text;
begin
  execute p_sql;
  return 'no error';
exception when others then
  get stacked diagnostics v_hint = pg_exception_hint;
  return v_hint;
end $$;

-- The names of the providers service_request(p_capability) answers, in order, as one string.
create function pg_temp.names(p_capability text) returns text language plpgsql as $$
declare v text;
begin
  select coalesce(string_agg(x ->> 'provider', ',' order by o), '') into v
    from jsonb_array_elements(api.service_request(null, p_capability) -> 'providers')
         with ordinality t(x, o);
  return v;
end $$;

-- ---- household A (Papa, a guardian on his phone) and B (Bea, the same) ---------------------
create temp table sa as
  select api.setup_household('dev-setup', 'A', 'a@example.org', 'longpassword1', 'Papa', '#111111', '123456') r;
grant all on sa to public;
insert into ids select 'hh_a', (r ->> 'household_id')::uuid from sa;
insert into ids select 'papa', (r ->> 'profile_id')::uuid from sa;
insert into app.device (household_id, auth_user_id, label, class, register, profile_id)
  select pg_temp.id('hh_a'), p.auth_user_id, 'Papa-Phone', 'personal', 'adult', p.id
    from app.profile p where p.id = pg_temp.id('papa');
insert into devs select 'papa', d.auth_user_id, d.id, d.household_id, 'personal'
  from app.device d where d.label = 'Papa-Phone';

insert into app.household (name) values ('B');
insert into ids select 'hh_b', id from app.household where name = 'B';
with ins as (insert into app.profile (household_id, display_name, role, auth_user_id)
  select pg_temp.id('hh_b'), 'Bea', 'guardian', app.create_auth_user('bea@example.org', 'longpassword1') returning id)
insert into ids select 'bea', id from ins;
insert into app.device (household_id, auth_user_id, label, class, register, profile_id)
  select pg_temp.id('hh_b'), p.auth_user_id, 'Bea-Phone', 'personal', 'adult', p.id
    from app.profile p where p.id = pg_temp.id('bea');
insert into devs select 'bea', d.auth_user_id, d.id, d.household_id, 'personal'
  from app.device d where d.label = 'Bea-Phone';

-- ---- the tables of the module -----------------------------------------------------------------
select is((select string_agg(table_name, ',' order by table_name) from app.module_table where module = 'services'),
  'service_provider,service_secret', 'the providers and the keys belong to the module');
select ok(not exists (select 1 from app.module_table where table_name = 'service_cache'),
  'the cache of public facts has no household and is not guarded');
select is((select count(*)::int from pg_policy p join pg_class c on c.oid = p.polrelid
            where c.relname = 'service_secret' and 'authenticated'::regrole::oid = any (p.polroles)),
  0, 'the keys still have no policy for a device role');

-- ---- on: both families set up a provider with a key --------------------------------------------
select pg_temp.act_as_dev('papa');
select lives_ok($$ select api.service_provider_set(null, 'open-meteo',
  '{"enabled": true, "capabilities": ["forecast", "geocode"], "position": 0}') $$, 'on: a guardian switches a provider on');
select lives_ok($$ select api.service_provider_set(null, 'openweathermap',
  '{"enabled": true, "capabilities": ["forecast"], "key": "abcdefghijkl1234"}') $$, 'on: and one with a key');
select is((select count(*)::int from api.service_providers), 2, 'on: the household reads its providers');
select is(pg_temp.names('forecast'), 'open-meteo,openweathermap', 'on: the door lists them in order');
select pg_temp.act_as_dev('bea');
select lives_ok($$ select api.service_provider_set(null, 'openweathermap',
  '{"enabled": true, "capabilities": ["forecast"], "key": "bbbbbbbbbbbb5678"}') $$, 'on: B sets up its own');
select pg_temp.as_service();
select is(api.service_secrets(pg_temp.id('hh_a')), '{"openweathermap": "abcdefghijkl1234"}'::jsonb,
  'on: the service role reads A''s key');

-- ---- off ------------------------------------------------------------------------------------------
select pg_temp.act_as_dev('papa');
select lives_ok($$ select api.set_setting(null, 'module.services', 'false') $$, 'a guardian switches Wetter und Karten off');
select ok(not app.module_on('services'), 'off: the switch says so');
select is((select count(*)::int from api.service_providers), 0, 'off: the household''s devices read no provider');
select is(pg_temp.error_hint($$ select api.service_provider_set(null, 'open-meteo', '{"enabled": false}') $$),
  'module_off', 'off: switching a provider is refused');
select throws_ok($$ select api.service_provider_set(null, 'met-no', '{"enabled": true, "capabilities": ["forecast"]}') $$,
  'P0001', 'WW-MOD-001 module services is switched off', 'off: so is adding one, with WW-MOD-001');
select is(pg_temp.error_hint($$ select api.service_provider_set(null, 'openweathermap', '{"key": ""}') $$),
  'module_off', 'off: removing a key is refused too');
select throws_ok($$ select api.service_request(null, 'forecast') $$, 'P0001',
  'WW-MOD-001 module services is switched off', 'off: the door refuses a capability');
select is(pg_temp.error_hint($$ select api.service_request(null, null) $$), 'module_off',
  'off: and the guardian''s test and catalogue door');
select is(pg_temp.error_hint($$ select api.service_request(null, 'nonsense') $$), 'module_off',
  'off: the switch is asked before the question is checked');

select pg_temp.as_service();
select is(api.service_secrets(pg_temp.id('hh_a')), '{}'::jsonb, 'off: the service role gets no key of A');
select is(pg_temp.error_hint($$ select api.service_report(pg_temp.id('hh_a'), 'open-meteo', true, null) $$),
  'module_off', 'off: no call is counted for A');
select lives_ok($$ select api.service_cache_put('forecast:open-meteo:1.00,2.00', 'forecast', 'open-meteo', '{"days": []}', 60) $$,
  'off in A: the shared cache keeps working for the server');
select ok(api.service_cache_get(array['forecast:open-meteo:1.00,2.00']) ? 'forecast:open-meteo:1.00,2.00',
  'and answers');

select pg_temp.owner();
select is((select count(*)::int from app.service_provider where household_id = pg_temp.id('hh_a')), 2,
  'off: the providers are kept');
select is((select secret from app.service_secret where household_id = pg_temp.id('hh_a')), 'abcdefghijkl1234',
  'off: the key is kept');
select throws_ok($$ update app.service_secret set secret = 'other' where household_id = pg_temp.id('hh_a') $$,
  'P0001', 'WW-MOD-001 module services is switched off', 'off: the key cannot be changed behind the door');
select throws_ok($$ update app.service_provider set enabled = false where household_id = pg_temp.id('hh_a') $$,
  'P0001', 'WW-MOD-001 module services is switched off', 'off: nor a provider row by a job');

-- The export still holds the module (ADR-024: off keeps the data), without the keys.
select pg_temp.act_as_dev('papa');
select lives_ok($$ select set_config('test.export_a', api.household_export(null)::text, true) $$,
  'off: the family can export');
select is(jsonb_array_length(current_setting('test.export_a')::jsonb #> '{tables,service_provider}'), 2,
  'off: the export carries the providers');
select is(position('abcdefghijkl1234' in current_setting('test.export_a')), 0, 'and never the key');

-- ---- the other household is untouched -------------------------------------------------------------
select pg_temp.act_as_dev('bea');
select ok(app.module_on('services'), 'off in A: B''s module is on');
select is(pg_temp.names('forecast'), 'openweathermap', 'off in A: B''s door answers');
select lives_ok($$ select api.service_provider_set(null, 'open-meteo', '{"enabled": true, "capabilities": ["geocode"]}') $$,
  'off in A: B writes');
select pg_temp.as_service();
select is(api.service_secrets(pg_temp.id('hh_b')), '{"openweathermap": "bbbbbbbbbbbb5678"}'::jsonb,
  'off in A: the service role reads B''s key');
select is((api.service_report(pg_temp.id('hh_b'), 'openweathermap', true, null) ->> 'calls_today')::int, 1,
  'off in A: B''s call is counted');

-- ---- on again -------------------------------------------------------------------------------------
select pg_temp.act_as_dev('papa');
select lives_ok($$ select api.set_setting(null, 'module.services', 'true') $$, 'a guardian switches it on again');
select is((select string_agg(provider || ':' || has_key::text, ',' order by position) from api.service_providers),
  'open-meteo:false,openweathermap:true', 'on again: the providers are back, in their order, with the key');
select is(pg_temp.names('forecast'), 'open-meteo,openweathermap', 'on again: the door answers as before');
select pg_temp.as_service();
select is(api.service_secrets(pg_temp.id('hh_a')), '{"openweathermap": "abcdefghijkl1234"}'::jsonb,
  'on again: the key is the one set before');

-- ---- deleting a household with the module off -----------------------------------------------------
select pg_temp.act_as_dev('papa');
select api.set_setting(null, 'module.services', 'false');
select pg_temp.owner();
select lives_ok($$ delete from app.household where id = pg_temp.id('hh_a') $$,
  'a household with Wetter und Karten off can be deleted');
select is((select count(*)::int from app.service_provider where household_id = pg_temp.id('hh_a'))
        + (select count(*)::int from app.service_secret where household_id = pg_temp.id('hh_a')), 0,
  'its providers and keys go with it');

select * from finish();
rollback;
