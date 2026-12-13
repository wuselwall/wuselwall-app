begin;
select plan(229);

-- Photos (specs/32, ADR-025, issue #410), migrations/20261213110000_photos.sql: a module born
-- off, the source rows a guardian keeps, the address no device reads, the write-only keys, the
-- door the Edge Function asks first (open to the wall and to children), the service-role
-- functions, the audit and the export. Start from an empty system, whatever the database already
-- holds (all rolled back).
delete from app.household;
delete from app.setup_token;
insert into app.setup_token (token_hash) values (encode(extensions.digest('dev-setup', 'sha256'), 'hex'));

create temp table ids (name text primary key, id uuid);
grant all on ids to public;
create temp table devs (name text primary key, usr uuid, dev uuid, hh uuid, cls text);
grant all on devs to public;
create temp table users (name text primary key, usr uuid);
grant all on users to public;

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

create function pg_temp.add_dev(p_name text, p_user text, p_hh text, p_profile text, p_class text,
  p_register text, p_revoked boolean default false) returns void language plpgsql as $$
declare
  v_id  uuid := gen_random_uuid();
  v_usr uuid := (select usr from users where name = p_user);
  v_hh  uuid := pg_temp.id(p_hh);
begin
  insert into app.device (id, household_id, auth_user_id, label, class, register, profile_id, revoked_at)
  values (v_id, v_hh, v_usr, p_name, p_class, p_register, pg_temp.id(p_profile),
          case when p_revoked then now() end);
  insert into devs values (p_name, v_usr, v_id, v_hh, p_class);
end $$;

-- The Edge Function's identity: the service role, with its JWT claims.
create function pg_temp.as_service() returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', '{"role":"service_role"}', true);
  perform set_config('role', 'service_role', true);
end $$;

-- Sets a source as device p_dev.
create function pg_temp.set_src(p_dev text, p_provider text, p_config text) returns void language plpgsql as $$
begin
  perform pg_temp.act_as_dev(p_dev);
  perform api.photo_source_set(null, p_provider, p_config::jsonb);
  reset role;
end $$;

-- The hint of api.photo_source_set(null, p_provider, p_config) for the current role.
create function pg_temp.set_hint(p_provider text, p_config text) returns text language sql as $$
  select pg_temp.error_hint(format('select api.photo_source_set(null, %L, %L::jsonb)', p_provider, p_config))
$$;

-- "has_key:hint:secrets" of A's immich row, read as the owner.
create function pg_temp.key_state() returns text language sql as $$
  select (select has_key::text || ':' || coalesce(key_hint, 'none') from app.photo_source
           where household_id = pg_temp.id('hh_a') and provider = 'immich')
         || ':' || (select count(*)::text from app.photo_secret
                     where household_id = pg_temp.id('hh_a') and provider = 'immich')
$$;

-- ---- household A: Papa (guardian), Opa (an adult member), Kind (a child); B: Bea ------------------
create temp table sa as
  select api.setup_household('dev-setup', 'A', 'a@example.org', 'longpassword1', 'Papa', '#111111', '123456') r;
grant all on sa to public;
insert into ids select 'hh_a', (r ->> 'household_id')::uuid from sa;
insert into ids select 'papa', (r ->> 'profile_id')::uuid from sa;
insert into users select 'papa', auth_user_id from app.profile where id = pg_temp.id('papa');
insert into users select n, app.create_auth_user(n || '@example.org', 'longpassword1')
  from unnest(array['bea', 'opa', 'kind', 'papa_old', 'ipad', 'kiosk']) n;

insert into app.household (name) values ('B');
insert into ids select 'hh_b', id from app.household where name = 'B';
with ins as (insert into app.profile (household_id, display_name, role, auth_user_id)
  select pg_temp.id('hh_b'), 'Bea', 'guardian', usr from users where name = 'bea' returning id)
insert into ids select 'bea', id from ins;
with ins as (insert into app.profile (household_id, display_name, role, auth_user_id)
  select pg_temp.id('hh_a'), 'Opa', 'member', usr from users where name = 'opa' returning id)
insert into ids select 'opa', id from ins;
with ins as (insert into app.profile (household_id, display_name, role, kind)
  select pg_temp.id('hh_a'), 'Kind', 'member', 'child' returning id)
insert into ids select 'kind', id from ins;

select pg_temp.add_dev('papa', 'papa', 'hh_a', 'papa', 'personal', 'adult');
select pg_temp.add_dev('bea', 'bea', 'hh_b', 'bea', 'personal', 'adult');
select pg_temp.add_dev('opa', 'opa', 'hh_a', 'opa', 'personal', 'adult');
select pg_temp.add_dev('kind', 'kind', 'hh_a', 'kind', 'personal', 'kid');
select pg_temp.add_dev('ipad', 'ipad', 'hh_a', null, 'shared', 'adult');
select pg_temp.add_dev('kiosk', 'kiosk', 'hh_a', null, 'kiosk', 'kiosk');

-- ---- 1. The announcement, the settings and the shape ---------------------------------------------
select ok(api.server_info() -> 'features' ?& array['photos', 'pocket-money', 'adult-settings-pin', 'modules'],
  'the server announces photos and keeps what it announced before');
select is(api.server_info() ->> 'api_version', '2', 'the api version did not change');
select is((select string_agg(key || '=' || default_value::text || ' ' || scope || ' ' || type || ' ' || constraints::text
                             || ' ' || self_service::text, '; ' order by key)
             from app.setting_definition where key = 'module.photos' or key like 'photos.%'),
  'module.photos=false household boolean {} false; photos.memories=true household boolean {} false; '
  || 'photos.screensaver=true household boolean {} false; '
  || 'photos.screensaver_minutes=5 household integer {"max": 60, "min": 2} false; '
  || 'photos.trip_weeks=4 household integer {"max": 12, "min": 0} false',
  'the five settings exist with their defaults and ranges; the module is born off');
select is((select string_agg(table_name, ',' order by table_name) from app.module_table where module = 'photos'),
  'photo_secret,photo_source', 'the sources and the keys belong to the module');
select hasnt_column('app', 'photo_source', 'secret', 'the source row never holds the key');
select hasnt_column('api', 'photo_sources', 'base_url', 'the view has no address');
select is((select count(*)::int from pg_policy p join pg_class c on c.oid = p.polrelid
            where c.relname = 'photo_secret' and 'authenticated'::regrole::oid = any (p.polroles)),
  0, 'the keys have no policy for a device role');
select is((select string_agg(r || ':' || has_column_privilege(r, 'app.photo_source', 'base_url', 'select')::text, ',' order by r)
             from unnest(array['anon', 'authenticated']) r),
  'anon:false,authenticated:false', 'no device role holds a select privilege on the address');
select ok(has_column_privilege('authenticated', 'app.photo_source', 'provider', 'select')
          and not has_table_privilege('authenticated', 'app.photo_source', 'select')
          and not has_table_privilege('authenticated', 'app.photo_source', 'insert, update, delete')
          and not has_any_column_privilege('authenticated', 'app.photo_secret', 'select'),
  'a device reads the other columns only, writes nothing and reads nothing of the keys');
select is((select relrowsecurity::text || ':' || relforcerowsecurity::text || ',' from pg_class
            where oid = 'app.photo_source'::regclass)
          || (select relrowsecurity::text || ':' || relforcerowsecurity::text from pg_class
               where oid = 'app.photo_secret'::regclass),
  'true:true,true:true', 'both tables have row level security enabled and forced');

-- ---- 2. Born off: nothing passes ------------------------------------------------------------------
select pg_temp.act_as_dev('papa');
select ok(not app.module_on('photos'), 'a family starts with photos off');
select throws_ok($$ select api.photo_source_set(null, 'immich', '{"enabled": true, "base_url": "https://photos.example.org"}') $$,
  'P0001', 'WW-MOD-001 module photos is switched off', 'off: a guardian cannot connect a source, with WW-MOD-001');
select throws_ok($$ select api.photo_request(null, false) $$, 'P0001', 'WW-MOD-001 module photos is switched off',
  'off: the door refuses');
select is(pg_temp.error_hint($$ select api.photo_request(null, true) $$), 'module_off', 'off: also the guardian''s door');
select is(api.photo_source_admin(null), '[]'::jsonb, 'off: no address is listed');
select pg_temp.act_as_dev('kiosk');
select is(pg_temp.error_hint($$ select api.photo_request(null, false) $$), 'module_off', 'off: the wall is refused too');
reset role;
select throws_ok($$ insert into app.photo_source (household_id, provider, base_url)
                    values (pg_temp.id('hh_a'), 'immich', 'https://photos.example.org') $$,
  'P0001', 'WW-MOD-001 module photos is switched off', 'off: not even a job writes a source');
select pg_temp.as_service();
select is(api.photo_secrets(pg_temp.id('hh_a')), '{}'::jsonb, 'off: the service role gets no key');
reset role;

select pg_temp.act_as_dev('papa');
select lives_ok($$ select api.set_setting(null, 'module.photos', 'true') $$, 'a guardian switches photos on');
select pg_temp.act_as_dev('bea');
select lives_ok($$ select api.set_setting(null, 'module.photos', 'true') $$, 'and so does the other family');
reset role;

-- ---- 3. A guardian connects a source ----------------------------------------------------------------
select lives_ok($$ select pg_temp.set_src('papa', 'immich',
  '{"enabled": true, "base_url": " HTTPS://Photos.Example.org:2283/immich/ ", "key": "abcdefghijkl1234", "album": {"id": "a1b2-c3_d4", "name": " Familie "}}') $$,
  'a guardian connects a library with its address, key and album');
select is((select enabled::text || '|' || base_url || '|' || album_id || '|' || album_name || '|' || has_key::text
             from app.photo_source where household_id = pg_temp.id('hh_a') and provider = 'immich'),
  'true|https://photos.example.org:2283/immich|a1b2-c3_d4|Familie|true',
  'the address is stored with a lower-case host and without a trailing slash, the album name trimmed');
select is((select secret from app.photo_secret where household_id = pg_temp.id('hh_a') and provider = 'immich'),
  'abcdefghijkl1234', 'the key itself is in the secret table');
select is((select updated_by_profile_id from app.photo_source where household_id = pg_temp.id('hh_a')), pg_temp.id('papa'),
  'the row says who changed it');

select pg_temp.act_as_dev('papa');
select is((select has_key::text || ':' || key_hint || ':' || calls_today::text || ':' || album_name from api.photo_sources where provider = 'immich'),
  'true:…1234:0:Familie', 'the household reads that there is a key, its last four characters, no calls and the album');
select ok(not exists (select 1 from api.photo_sources p
                       where to_jsonb(p)::text like '%photos.example.org%' or to_jsonb(p)::text like '%abcdefghijkl1234%'),
  'the view shows neither the address nor the key');
select is(api.photo_source_admin(null), '[{"provider": "immich", "base_url": "https://photos.example.org:2283/immich"}]'::jsonb,
  'a guardian reads the address through its own function');
select is(api.photo_request(null, false), jsonb_build_object('household_id', pg_temp.id('hh_a'), 'sources', jsonb_build_array(
    jsonb_build_object('provider', 'immich', 'base_url', 'https://photos.example.org:2283/immich', 'album_id', 'a1b2-c3_d4',
                       'has_key', true, 'calls_today', 0))),
  'the door answers the household and its enabled sources, with the address for the Edge Function');

-- ---- 4. The address and the key never leave ----------------------------------------------------------
select throws_ok($$ select base_url from app.photo_source $$, '42501', null, 'a guardian''s device cannot read the address from the table');
select throws_ok($$ select * from app.photo_source $$, '42501', null, 'nor with a star');
select throws_ok($$ select count(*) from app.photo_source where base_url like 'https://a%' $$, '42501', null, 'nor probe it in a filter');
select throws_ok($$ select count(*) from app.photo_secret $$, '42501', null, 'nor read the secret table');
select throws_ok($$ update app.photo_source set enabled = false $$, '42501', null, 'nor write the table');
select pg_temp.act_as_dev('opa');
select throws_ok($$ select base_url from app.photo_source $$, '42501', null, 'an adult member''s device cannot read the address');
select throws_ok($$ select count(*) from app.photo_secret $$, '42501', null, 'nor the keys');
select pg_temp.act_as_dev('kind');
select throws_ok($$ select base_url from app.photo_source $$, '42501', null, 'nor a child''s device the address');
select throws_ok($$ select count(*) from app.photo_secret $$, '42501', null, 'nor the keys');
select pg_temp.act_as_dev('kiosk');
select throws_ok($$ select base_url from app.photo_source $$, '42501', null, 'nor the wall the address');
select throws_ok($$ select count(*) from app.photo_secret $$, '42501', null, 'nor the keys');
reset role;
set local role anon;
select throws_ok($$ select base_url from app.photo_source $$, '42501', null, 'an anonymous caller reads no address');
select throws_ok($$ select count(*) from app.photo_secret $$, '42501', null, 'no key');
select throws_ok($$ select count(*) from api.photo_sources $$, '42501', null, 'and no source view');
select throws_ok($$ select api.photo_source_set(null, 'immich', '{}') $$, '42501', null, 'it cannot set a source');
select throws_ok($$ select api.photo_request(null, false) $$, '42501', null, 'nor ask the door');
select throws_ok($$ select api.photo_source_admin(null) $$, '42501', null, 'nor ask for the address');
reset role;

-- ---- 5. Who may -------------------------------------------------------------------------------------
select pg_temp.act_as_dev('opa');
select is(pg_temp.set_hint('immich', '{"enabled": false}'), 'guardian_required', 'an adult who is no guardian cannot change a source');
select is(pg_temp.error_hint($$ select api.photo_source_admin(null) $$), 'guardian_required', 'nor read the address');
select is(pg_temp.error_hint($$ select api.photo_request(null, true) $$), 'guardian_required', 'nor pass the guardian''s door');
select is(jsonb_array_length(api.photo_request(null, false) -> 'sources'), 1, 'but passes the door for pictures');
select is((select count(*)::int from api.photo_sources), 1, 'and reads the state');

select pg_temp.act_as_dev('kind');
select is(pg_temp.set_hint('immich', '{"enabled": false}'), 'guardian_required', 'a child cannot change a source');
select is(pg_temp.error_hint($$ select api.photo_source_admin(null) $$), 'guardian_required', 'nor read the address');
select is(api.photo_request(null, false) ->> 'household_id', pg_temp.id('hh_a')::text, 'a child passes the door for pictures');
select is(pg_temp.error_hint($$ select api.photo_request(null, true) $$), 'guardian_required', 'and fails the guardian''s door');
select is((select count(*)::int from api.photo_sources), 1, 'a child''s device reads the state');

select pg_temp.act_as_dev('kiosk');
select is(jsonb_array_length(api.photo_request(null, false) -> 'sources'), 1, 'the wall passes the door with nobody acting');
select is(api.photo_request(pg_temp.id('kind'), false) ->> 'household_id', pg_temp.id('hh_a')::text, 'and with a child acting');
select is(pg_temp.error_hint(format($$ select api.photo_request(%L, true) $$, pg_temp.id('papa'))), 'kiosk_forbidden',
  'the wall fails the guardian''s door, whoever acts');
select isnt(pg_temp.error_hint($$ select api.photo_request(null, true) $$), 'no error', 'and with nobody acting');
select is(pg_temp.error_hint(format($$ select api.photo_source_set(%L, 'immich', '{"enabled": false}') $$, pg_temp.id('papa'))),
  'kiosk_forbidden', 'the wall changes no source');
select is(pg_temp.error_hint(format($$ select api.photo_source_admin(%L) $$, pg_temp.id('papa'))), 'kiosk_forbidden',
  'and reads no address');
select is(pg_temp.error_hint(format($$ select api.photo_request(%L, false) $$, pg_temp.id('bea'))), 'actor_invalid',
  'a profile of another household is no actor on the wall');
select is((select count(*)::int from api.photo_sources), 1, 'the wall reads the state');

select pg_temp.act_as_dev('ipad');
select is(jsonb_array_length(api.photo_request(null, false) -> 'sources'), 1, 'a shared device passes the door with nobody acting');
select is(pg_temp.error_hint(format($$ select api.photo_request(%L, false) $$, pg_temp.id('kind'))), 'no error', 'and with a child acting');
select is(pg_temp.error_hint(format($$ select api.photo_request(%L, true) $$, pg_temp.id('opa'))), 'guardian_required',
  'an adult member there fails the guardian''s door');
select is(pg_temp.error_hint(format($$ select api.photo_source_set(%L, 'immich', '{"enabled": false}') $$, pg_temp.id('kind'))),
  'guardian_required', 'and a child there changes no source');
select is(pg_temp.error_hint($$ select api.photo_source_set(null, 'immich', '{"enabled": false}') $$), 'actor_required',
  'a shared device must say who changes a source');
select is(pg_temp.error_hint(format($$ select api.photo_source_set(%L, 'immich', '{"enabled": true}') $$, pg_temp.id('papa'))),
  'guardian_required', 'a guardian there needs the PIN first');
select is(api.guardian_verify_pin(pg_temp.id('papa'), '123456') ->> 'ok', 'true', 'the guardian enters the PIN on the shared device');
select is(pg_temp.error_hint(format($$ select api.photo_source_set(%L, 'immich', '{"enabled": true}') $$, pg_temp.id('papa'))),
  'no error', 'inside the PIN window the guardian changes a source there');
select is(jsonb_array_length(api.photo_request(pg_temp.id('papa'), true) -> 'sources'), 1, 'and passes the guardian''s door');
select is(api.photo_source_admin(pg_temp.id('papa')) -> 0 ->> 'provider', 'immich', 'and reads the address');
select is(pg_temp.error_hint(format($$ select api.photo_source_set(%L, 'immich', '{"enabled": false}') $$, pg_temp.id('opa'))),
  'guardian_required', 'the window is the guardian''s: an adult member there still changes nothing');
reset role;
update app.device set guardian_verified_until = now() - interval '1 second' where id = (select dev from devs where name = 'ipad');
select pg_temp.act_as_dev('ipad');
select is(pg_temp.error_hint(format($$ select api.photo_source_set(%L, 'immich', '{"enabled": false}') $$, pg_temp.id('papa'))),
  'guardian_required', 'after the window the PIN is needed again');
reset role;
select is((select enabled from app.photo_source where household_id = pg_temp.id('hh_a') and provider = 'immich'), true,
  'no refusal changed the row');

-- ---- 6. Households and devices are kept apart ---------------------------------------------------------
select pg_temp.act_as_dev('bea');
select is((select count(*)::int from api.photo_sources), 0, 'another household sees no source');
select is(api.photo_request(null, false), jsonb_build_object('household_id', pg_temp.id('hh_b'), 'sources', '[]'::jsonb),
  'and the door answers for its own household only');
select is(api.photo_source_admin(null), '[]'::jsonb, 'it reads no address of the other');
select lives_ok($$ select api.photo_source_set(null, 'immich', '{"enabled": true, "base_url": "https://bilder.example.net"}') $$,
  'it connects its own source of the same kind');
select is((select count(*)::int from api.photo_sources), 1, 'and reads one row');
select is(api.photo_request(null, false) -> 'sources' -> 0 ->> 'base_url', 'https://bilder.example.net', 'the door lists its own');
select is(api.photo_source_admin(null) -> 0 ->> 'base_url', 'https://bilder.example.net', 'the guardian reads its own address');
select pg_temp.act_as_dev('papa');
select is(api.photo_request(null, true) -> 'sources', jsonb_build_array(
    jsonb_build_object('provider', 'immich', 'base_url', 'https://photos.example.org:2283/immich', 'album_id', 'a1b2-c3_d4',
                       'has_key', true, 'calls_today', 0)),
  'the first household''s door still lists only its own, unchanged');
reset role;

select pg_temp.add_dev('papa_old', 'papa_old', 'hh_a', 'papa', 'personal', 'adult', true);
select pg_temp.act_as_dev('papa_old');
select is(pg_temp.set_hint('immich', '{"enabled": false}'), 'device_revoked', 'a revoked device changes nothing');
select is(pg_temp.error_hint($$ select api.photo_request(null, false) $$), 'device_revoked', 'does not pass the door');
select is(pg_temp.error_hint($$ select api.photo_request(null, true) $$), 'device_revoked', 'either of them');
select is(pg_temp.error_hint($$ select api.photo_source_admin(null) $$), 'device_revoked', 'reads no address');
select is((select count(*)::int from api.photo_sources), 0, 'and sees no source');
reset role;
update app.device set revoked_at = now() where id = (select dev from devs where name = 'ipad');
select pg_temp.act_as_dev('ipad');
select is(pg_temp.error_hint($$ select api.photo_request(null, false) $$), 'device_revoked',
  'a revoked shared device does not pass the door with nobody acting');
reset role;
update app.device set revoked_at = null where id = (select dev from devs where name = 'ipad');

-- ---- 7. The key: hint, kept, removed, dropped with the address ----------------------------------------
select is(pg_temp.key_state(), 'true:…1234:1', 'the key and its hint, before');
select pg_temp.set_src('papa', 'immich', '{"enabled": false}');
select is(pg_temp.key_state(), 'true:…1234:1', 'a key that is not sent is kept');
select is((select enabled from app.photo_source where household_id = pg_temp.id('hh_a') and provider = 'immich'), false,
  'while the source is switched off');
select pg_temp.act_as_dev('papa');
select is(jsonb_array_length(api.photo_request(null, false) -> 'sources'), 0, 'a switched-off source is not at the door for pictures');
select is(jsonb_array_length(api.photo_request(null, true) -> 'sources'), 1, 'but at the guardian''s');
reset role;
select pg_temp.set_src('papa', 'immich', '{"enabled": true}');
select is((select base_url || '|' || album_id from app.photo_source where household_id = pg_temp.id('hh_a') and provider = 'immich'),
  'https://photos.example.org:2283/immich|a1b2-c3_d4', 'what is not sent stays: the address and the album');

select pg_temp.set_src('papa', 'immich', '{"key": "short1"}');
select is(pg_temp.key_state(), 'true:…:1', 'a key under twelve characters shows no characters of itself');
select lives_ok($$ select pg_temp.set_src('papa', 'immich', '{"key": ""}') $$, 'an empty key removes it');
select is(pg_temp.key_state(), 'false:none:0', 'the flag, the hint and the secret are gone');

select pg_temp.set_src('papa', 'immich', '{"key": "  abcdefghijkl1234  "}');
select is((select secret from app.photo_secret where household_id = pg_temp.id('hh_a')), 'abcdefghijkl1234', 'a key is stored trimmed');
select pg_temp.set_src('papa', 'immich', '{"base_url": "https://PHOTOS.example.org:2283/immich//"}');
select is(pg_temp.key_state(), 'true:…1234:1', 'the same address written differently keeps the key');
select is((select album_id || ':' || album_name from app.photo_source where household_id = pg_temp.id('hh_a') and provider = 'immich'),
  'a1b2-c3_d4:Familie', 'and the album');
select lives_ok($$ select pg_temp.set_src('papa', 'immich', '{"base_url": "https://other.example.org"}') $$,
  'the address changes without a key');
select is(pg_temp.key_state(), 'false:none:0', 'and the key typed for the old address is gone');
select is((select base_url from app.photo_source where household_id = pg_temp.id('hh_a') and provider = 'immich'),
  'https://other.example.org', 'the new address is stored');
select is((select coalesce(album_id, 'none') || ':' || coalesce(album_name, 'none') from app.photo_source
            where household_id = pg_temp.id('hh_a') and provider = 'immich'), 'none:none',
  'and the album of the old library is gone with it');
select pg_temp.as_service();
select is(api.photo_secrets(pg_temp.id('hh_a')), '{}'::jsonb, 'the service role finds no key to send to the new address');
reset role;
select lives_ok($$ select pg_temp.set_src('papa', 'immich', '{"base_url": "https://photos.example.org", "key": "zzzzzzzzzzzz9876"}') $$,
  'an address changes together with its key');
select is(pg_temp.key_state(), 'true:…9876:1', 'and that key is kept');
select pg_temp.set_src('papa', 'immich', '{"album": {"id": "old-album", "name": "Alt"}}');
select pg_temp.set_src('papa', 'immich',
  '{"base_url": "https://third.example.org", "key": "zzzzzzzzzzzz9876", "album": {"id": "new-album", "name": "Neu"}}');
select is((select album_id || ':' || album_name from app.photo_source where household_id = pg_temp.id('hh_a') and provider = 'immich'),
  'new-album:Neu', 'an album sent with the new address is kept');
select pg_temp.set_src('papa', 'immich', '{"base_url": "https://fourth.example.org", "album": null}');
select is((select coalesce(album_id, 'none') || ':' || has_key::text from app.photo_source
            where household_id = pg_temp.id('hh_a') and provider = 'immich'), 'none:false',
  'a new address with the whole library and no key leaves neither');
select pg_temp.set_src('papa', 'immich', '{"key": "abcdefghijkl1234"}');
select pg_temp.set_src('papa', 'immich', '{"base_url": "https://[2001:db8::1]:8443", "key": ""}');
select is(pg_temp.key_state(), 'false:none:0', 'a new address with an emptied key leaves none');
select pg_temp.set_src('papa', 'immich', '{"base_url": "https://photos.example.org:2283/immich", "key": "abcdefghijkl1234"}');

select lives_ok($$ select pg_temp.set_src('papa', 'immich', '{"album": null}') $$, 'the album is set back to the whole library');
select is((select coalesce(album_id, 'none') || ':' || coalesce(album_name, 'none') from app.photo_source
            where household_id = pg_temp.id('hh_a') and provider = 'immich'), 'none:none', 'no album is stored');
select pg_temp.act_as_dev('papa');
select is(api.photo_request(null, false) -> 'sources' -> 0 -> 'album_id', 'null'::jsonb, 'and the door says so');
reset role;
select pg_temp.set_src('papa', 'immich', '{"album": {"id": "a1b2-c3_d4", "name": "Familie"}}');

-- ---- 8. What is refused -----------------------------------------------------------------------------
select pg_temp.act_as_dev('papa');
select is(pg_temp.set_hint('immich', '{"base_url": "http://photos.example.org"}'), 'photo_invalid', 'an address without https');
select is(pg_temp.set_hint('immich', '{"base_url": "ftp://photos.example.org"}'), 'photo_invalid', 'another scheme');
select is(pg_temp.set_hint('immich', '{"base_url": "photos.example.org"}'), 'photo_invalid', 'no scheme');
select is(pg_temp.set_hint('immich', '{"base_url": "https://user:secret@photos.example.org"}'), 'photo_invalid', 'a user and password in the address');
select is(pg_temp.set_hint('immich', '{"base_url": "https://user@photos.example.org"}'), 'photo_invalid', 'a user in the address');
select is(pg_temp.set_hint('immich', '{"base_url": "https://photos.example.org/?key=1"}'), 'photo_invalid', 'a query');
select is(pg_temp.set_hint('immich', '{"base_url": "https://photos.example.org?key=1"}'), 'photo_invalid', 'a query without a path');
select is(pg_temp.set_hint('immich', '{"base_url": "https://photos.example.org/a#b"}'), 'photo_invalid', 'a fragment');
select is(pg_temp.set_hint('immich', '{"base_url": ""}'), 'photo_invalid', 'an empty address');
select is(pg_temp.set_hint('immich', '{"base_url": "   "}'), 'photo_invalid', 'an address of blanks');
select is(pg_temp.set_hint('immich', '{"base_url": null}'), 'photo_invalid', 'a null address');
select is(pg_temp.set_hint('immich', '{"base_url": 12}'), 'photo_invalid', 'an address that is no string');
select is(pg_temp.set_hint('immich', '{"base_url": "https://"}'), 'photo_invalid', 'no host');
select is(pg_temp.set_hint('immich', '{"base_url": "https:///immich"}'), 'photo_invalid', 'a path without a host');
select is(pg_temp.set_hint('immich', '{"base_url": "https://photos_home.example.org"}'), 'photo_invalid', 'a host with an underscore');
select is(pg_temp.set_hint('immich', '{"base_url": "https://photos..example.org"}'), 'photo_invalid', 'an empty host label');
select is(pg_temp.set_hint('immich', '{"base_url": "https://photos.example.org:0"}'), 'photo_invalid', 'port 0');
select is(pg_temp.set_hint('immich', '{"base_url": "https://photos.example.org:65536"}'), 'photo_invalid', 'a port past 65535');
select is(pg_temp.set_hint('immich', '{"base_url": "https://photos.example.org:"}'), 'photo_invalid', 'a colon without a port');
select is(pg_temp.set_hint('immich', '{"base_url": "https://photos.example.org/a b"}'), 'photo_invalid', 'a blank in the path');
select is(pg_temp.set_hint('immich', '{"base_url": "https://photos.example.org\\\\evil.example.net"}'), 'photo_invalid', 'a backslash');
select is(pg_temp.set_hint('immich', jsonb_build_object('base_url', 'https://photos.example.org/' || repeat('a', 174))::text),
  'photo_invalid', 'an address of 201 characters');
select is(pg_temp.set_hint('wide-lib', jsonb_build_object('base_url', 'https://photos.example.org/' || repeat('a', 173))::text),
  'no error', 'but 200 are taken');
select is(pg_temp.set_hint('new-lib', '{"enabled": true, "key": "abcdefghijkl1234"}'), 'photo_invalid', 'a new source without an address');

select is(pg_temp.set_hint('immich', '{"album": "a1"}'), 'photo_invalid', 'an album that is a string');
select is(pg_temp.set_hint('immich', '{"album": ["a1"]}'), 'photo_invalid', 'an album that is an array');
select is(pg_temp.set_hint('immich', '{"album": {"id": "a1"}}'), 'photo_invalid', 'an album without a name');
select is(pg_temp.set_hint('immich', '{"album": {"name": "Familie"}}'), 'photo_invalid', 'an album without an id');
select is(pg_temp.set_hint('immich', '{"album": {"id": 7, "name": "Familie"}}'), 'photo_invalid', 'an album id that is no string');
select is(pg_temp.set_hint('immich', '{"album": {"id": "", "name": "Familie"}}'), 'photo_invalid', 'an empty album id');
select is(pg_temp.set_hint('immich', '{"album": {"id": "a/../b", "name": "Familie"}}'), 'photo_invalid', 'an album id with a slash');
select is(pg_temp.set_hint('immich', '{"album": {"id": "a b", "name": "Familie"}}'), 'photo_invalid', 'an album id with a blank');
select is(pg_temp.set_hint('immich', jsonb_build_object('album', jsonb_build_object('id', repeat('a', 101), 'name', 'Familie'))::text),
  'photo_invalid', 'an album id of 101 characters');
select is(pg_temp.set_hint('immich', '{"album": {"id": "a1", "name": "  "}}'), 'photo_invalid', 'an album name of blanks');
select is(pg_temp.set_hint('immich', jsonb_build_object('album', jsonb_build_object('id', 'a1', 'name', repeat('n', 121)))::text),
  'photo_invalid', 'an album name of 121 characters');
select is(pg_temp.set_hint('immich', jsonb_build_object('album', jsonb_build_object('id', repeat('a', 100), 'name', repeat('n', 120)))::text),
  'no error', 'but an id of 100 and a name of 120 are taken');

select is(pg_temp.set_hint('immich', '{"enabled": "yes"}'), 'photo_invalid', 'an enabled that is no boolean');
select is(pg_temp.set_hint('immich', '{"key": 12345678}'), 'photo_invalid', 'a key that is no string');
select is(pg_temp.set_hint('immich', '{"key": null}'), 'photo_invalid', 'a null key');
select is(pg_temp.set_hint('immich', '{"key": "   "}'), 'photo_invalid', 'a key of blanks');
select is(pg_temp.set_hint('immich', jsonb_build_object('key', repeat('k', 501))::text), 'photo_invalid', 'a key of 501 characters');
select is(pg_temp.set_hint('X', '{"base_url": "https://photos.example.org"}'), 'photo_invalid', 'a provider id in capitals');
select is(pg_temp.set_hint('a', '{"base_url": "https://photos.example.org"}'), 'photo_invalid', 'a one-letter id');
select is(pg_temp.set_hint('immich', '[]'), 'photo_invalid', 'a config that is no object');
select throws_ok($$ select api.photo_source_set(null, 'immich', '{"base_url": "http://photos.example.org"}') $$,
  '22023', 'WW-PHO-001 photo source invalid', 'the refusal carries WW-PHO-001');
reset role;
select is((select string_agg(provider, ',' order by provider) from app.photo_source where household_id = pg_temp.id('hh_a')),
  'immich,wide-lib', 'no refusal wrote a row');
select is((select base_url || '|' || has_key::text from app.photo_source where household_id = pg_temp.id('hh_a') and provider = 'immich'),
  'https://photos.example.org:2283/immich|true', 'or changed the address or the key');
select pg_temp.set_src('papa', 'immich', '{"album": {"id": "a1b2-c3_d4", "name": "Familie"}}');

-- ---- 9. The service role ----------------------------------------------------------------------------
select pg_temp.act_as_dev('papa');
select throws_like(format($$ select api.photo_secrets(%L) $$, pg_temp.id('hh_a')), '%permission denied%',
  'a guardian''s device cannot read the keys');
select throws_like(format($$ select api.photo_report(%L, 'immich', 1, true, null) $$, pg_temp.id('hh_a')), '%permission denied%',
  'nor report a call');
select pg_temp.act_as_dev('kiosk');
select throws_like(format($$ select api.photo_secrets(%L) $$, pg_temp.id('hh_a')), '%permission denied%', 'nor the wall');
reset role;
set local role anon;
select throws_like($$ select api.photo_secrets(null) $$, '%permission denied%', 'an anonymous caller cannot read the keys either');
select throws_like($$ select api.photo_report(null, 'immich', 1, true, null) $$, '%permission denied%', 'nor report');
reset role;
select is((select string_agg(f, ',' order by f) from unnest(array['api.photo_secrets(uuid)',
  'api.photo_report(uuid,text,integer,boolean,text)']) f
  where has_function_privilege('service_role', f, 'execute') and not has_function_privilege('authenticated', f, 'execute')
    and not has_function_privilege('anon', f, 'execute')),
  'api.photo_report(uuid,text,integer,boolean,text),api.photo_secrets(uuid)', 'only the service role may execute the two functions');

select set_config('request.jwt.claims', '{"role":"authenticated"}', true);
set local role service_role;
select throws_like(format($$ select api.photo_secrets(%L) $$, pg_temp.id('hh_a')), '%service role required%',
  'the grant alone is not enough: the JWT must be the service role''s');
select is(pg_temp.error_hint(format($$ select api.photo_report(%L, 'immich', 1, true, null) $$, pg_temp.id('hh_a'))),
  'service_role_required', 'for both of them');
reset role;
select pg_temp.as_service();

select is(api.photo_secrets(pg_temp.id('hh_a')), '{"immich": "abcdefghijkl1234"}'::jsonb, 'the service role reads the household''s key');
select is(api.photo_secrets(pg_temp.id('hh_b')), '{}'::jsonb, 'another household has none');

select is(api.photo_report(pg_temp.id('hh_a'), 'immich', 3, true, null), '{"calls_today": 3}'::jsonb, 'the first calls of the day are counted');
select is(api.photo_report(pg_temp.id('hh_a'), 'immich', 2, true, null), '{"calls_today": 5}'::jsonb, 'and added to');
reset role;
select is((select last_ok_at is not null and last_error is null from app.photo_source
            where household_id = pg_temp.id('hh_a') and provider = 'immich'), true, 'a success is recorded');
select pg_temp.as_service();
select is(api.photo_report(pg_temp.id('hh_a'), 'immich', 1, false, repeat('e', 100)) ->> 'calls_today', '6', 'a failure counts its calls');
select is(api.photo_report(pg_temp.id('hh_a'), 'immich', 0, false, 'photos_limit') ->> 'calls_today', '6', 'a refusal without a call counts none');
reset role;
select is((select last_error from app.photo_source where household_id = pg_temp.id('hh_a') and provider = 'immich'),
  'photos_limit', 'and keeps a short code');
select pg_temp.as_service();
select api.photo_report(pg_temp.id('hh_a'), 'immich', 0, false, repeat('e', 100));
reset role;
select is((select length(last_error) from app.photo_source where household_id = pg_temp.id('hh_a') and provider = 'immich'),
  60, 'cut at 60 characters');
select pg_temp.act_as_dev('papa');
select is((select calls_today::text || ':' || (last_error is not null)::text from api.photo_sources where provider = 'immich'),
  '6:true', 'the household sees today''s calls and that the last one failed');
reset role;
update app.photo_source set calls_day = current_date - 1 where household_id = pg_temp.id('hh_a') and provider = 'immich';
select pg_temp.act_as_dev('kind');
select is((select calls_today from api.photo_sources where provider = 'immich'), 0, 'a counter of an earlier day reads zero');
select is(api.photo_request(null, false) -> 'sources' -> 0 ->> 'calls_today', '0', 'also at the door');
reset role;
select pg_temp.as_service();
select is(api.photo_report(pg_temp.id('hh_a'), 'immich', 4, true, null) ->> 'calls_today', '4', 'a new day starts the counter again');
reset role;
select is((select calls_day::text || ':' || coalesce(last_error, 'none') from app.photo_source
            where household_id = pg_temp.id('hh_a') and provider = 'immich'),
  current_date::text || ':none', 'on today''s date, and a success clears the error');
select pg_temp.as_service();
select is(pg_temp.error_hint(format($$ select api.photo_report(%L, 'wide-lib', 1, true, null) $$, pg_temp.id('hh_b'))), 'photo_invalid',
  'a source only another household has is refused');
select is(pg_temp.error_hint(format($$ select api.photo_report(%L, 'immich', 1, null, null) $$, pg_temp.id('hh_a'))), 'photo_invalid',
  'an outcome that is neither ok nor failed is refused');
select is(pg_temp.error_hint(format($$ select api.photo_report(%L, 'immich', null, true, null) $$, pg_temp.id('hh_a'))), 'photo_invalid',
  'a call count that is missing');
select is(pg_temp.error_hint(format($$ select api.photo_report(%L, 'immich', -1, true, null) $$, pg_temp.id('hh_a'))), 'photo_invalid',
  'a negative one');
select is(pg_temp.error_hint(format($$ select api.photo_report(%L, 'immich', 1001, true, null) $$, pg_temp.id('hh_a'))), 'photo_invalid',
  'and one past 1000');
select is(api.photo_report(pg_temp.id('hh_b'), 'immich', 1, true, null) ->> 'calls_today', '1', 'household B counts for itself');
reset role;
select is((select calls_today from app.photo_source where household_id = pg_temp.id('hh_a') and provider = 'immich'), 4,
  'and a report counts for one household only');

-- ---- 10. The audit ----------------------------------------------------------------------------------
select ok(not exists (select 1 from app.audit_log
                       where diff::text like '%abcdefghijkl1234%' or diff::text like '%short1%' or diff::text like '%zzzzzzzzzzzz9876%'),
  'no audit row holds a key');
select ok(not exists (select 1 from app.audit_log where diff::text like '%example.org%' or diff::text like '%2001:db8%'),
  'nor a library''s address');
select ok(exists (select 1 from app.audit_log where household_id = pg_temp.id('hh_a') and entity_type = 'photo_source'
                    and action = 'create' and diff ->> 'provider' = 'immich' and diff ->> 'key' = 'set'
                    and diff ->> 'base_url' = 'set' and actor_profile_id = pg_temp.id('papa')),
  'connecting a source is audited: who, that an address and a key were set');
select ok(exists (select 1 from app.audit_log where household_id = pg_temp.id('hh_a') and entity_type = 'photo_source'
                    and action = 'update' and diff ->> 'base_url' = 'changed' and diff ->> 'key' = 'removed'),
  'a changed address that dropped the key says both');
select ok(exists (select 1 from app.audit_log where household_id = pg_temp.id('hh_a') and entity_type = 'photo_source'
                    and action = 'update' and not diff ? 'base_url' and not diff ? 'key' and diff ->> 'enabled' = 'false'),
  'a switch alone says nothing of address or key');

-- ---- 11. The export ---------------------------------------------------------------------------------
select is((select omit from app.export_table where name = 'photo_source'),
  array['calls_day', 'calls_today', 'last_ok_at', 'last_error'], 'the source rows are exported without their counters');
select is((select count(*)::int from app.export_table where name = 'photo_secret'), 0, 'the keys never are');
select pg_temp.act_as_dev('papa');
select is((select r from (select jsonb_array_elements(api.household_export_page(null, 'photo_source', null, 100) -> 'rows') r) q
            where r ->> 'provider' = 'immich') ?| array['calls_today', 'calls_day', 'last_ok_at', 'last_error', 'secret'],
  false, 'an exported row holds no counter and no key');
select is((select r ->> 'key_hint' from (select jsonb_array_elements(api.household_export_page(null, 'photo_source', null, 100) -> 'rows') r) q
            where r ->> 'provider' = 'immich'), '…1234', 'only the hint');
select lives_ok($$ select set_config('test.export_a', api.household_export(null)::text, true) $$, 'the family exports');
select is(jsonb_array_length(current_setting('test.export_a')::jsonb #> '{tables,photo_source}'), 2, 'the export carries the sources');
select is(position('abcdefghijkl1234' in current_setting('test.export_a')), 0, 'and never the key');
select ok(not current_setting('test.export_a')::jsonb -> 'tables' ? 'photo_secret', 'nor the secret table');
select is(position('bilder.example.net' in current_setting('test.export_a')), 0, 'nor anything of another household');

-- ---- 12. Off again: everything stops, everything stays ------------------------------------------------
select lives_ok($$ select api.set_setting(null, 'module.photos', 'false') $$, 'a guardian switches photos off');
select is((select count(*)::int from api.photo_sources), 0, 'off: the household''s devices read no source');
select is(pg_temp.set_hint('immich', '{"enabled": false}'), 'module_off', 'off: changing a source is refused');
select is(pg_temp.set_hint('immich', '{"key": ""}'), 'module_off', 'off: removing a key is refused too');
select is(pg_temp.set_hint('immich', '{"base_url": "http://nonsense"}'), 'module_off', 'off: the switch is asked before the address is checked');
select is(pg_temp.error_hint($$ select api.photo_request(null, false) $$), 'module_off', 'off: the door refuses');
select is(pg_temp.error_hint($$ select api.photo_request(null, true) $$), 'module_off', 'off: also the guardian''s');
select is(api.photo_source_admin(null), '[]'::jsonb, 'off: no address is listed');
select pg_temp.act_as_dev('kiosk');
select is(pg_temp.error_hint($$ select api.photo_request(null, false) $$), 'module_off', 'off: the wall is refused');
select is((select count(*)::int from api.photo_sources), 0, 'off: and reads no source');
select pg_temp.act_as_dev('kind');
select is(pg_temp.error_hint($$ select api.photo_request(null, false) $$), 'module_off', 'off: a child is refused');
reset role;
select pg_temp.as_service();
select is(api.photo_secrets(pg_temp.id('hh_a')), '{}'::jsonb, 'off: the service role gets no key of A');
select is(pg_temp.error_hint(format($$ select api.photo_report(%L, 'immich', 1, true, null) $$, pg_temp.id('hh_a'))),
  'module_off', 'off: no call is counted for A');
reset role;
select is((select count(*)::int from app.photo_source where household_id = pg_temp.id('hh_a')), 2, 'off: the sources are kept');
select is((select secret from app.photo_secret where household_id = pg_temp.id('hh_a')), 'abcdefghijkl1234', 'off: the key is kept');
select throws_ok($$ update app.photo_secret set secret = 'other' where household_id = pg_temp.id('hh_a') $$,
  'P0001', 'WW-MOD-001 module photos is switched off', 'off: the key cannot be changed behind the door');

select pg_temp.act_as_dev('bea');
select is(api.photo_request(null, false) -> 'sources' -> 0 ->> 'provider', 'immich', 'off in A: B''s door answers');
select lives_ok($$ select api.photo_source_set(null, 'immich', '{"key": "bbbbbbbbbbbb5678"}') $$, 'off in A: B writes');
reset role;
select pg_temp.as_service();
select is(api.photo_secrets(pg_temp.id('hh_b')), '{"immich": "bbbbbbbbbbbb5678"}'::jsonb, 'off in A: the service role reads B''s key');
reset role;

select pg_temp.act_as_dev('papa');
select lives_ok($$ select api.set_setting(null, 'module.photos', 'true') $$, 'a guardian switches it on again');
select is((select string_agg(provider || ':' || has_key::text, ',' order by provider) from api.photo_sources),
  'immich:true,wide-lib:false', 'on again: the sources are back, with the key');
select api.set_setting(null, 'module.photos', 'false');
reset role;

-- ---- 13. A household takes its sources and keys with it ------------------------------------------------
select lives_ok($$ delete from app.household where id = pg_temp.id('hh_a') $$, 'a household with photos off can be deleted');
select is((select count(*)::int from app.photo_source where household_id = pg_temp.id('hh_a'))
          + (select count(*)::int from app.photo_secret where household_id = pg_temp.id('hh_a')), 0,
  'its sources and its keys go with it');
select is((select count(*)::int from app.photo_source where household_id = pg_temp.id('hh_b'))
          + (select count(*)::int from app.photo_secret where household_id = pg_temp.id('hh_b')), 2, 'and only its own');

select * from finish();
rollback;
