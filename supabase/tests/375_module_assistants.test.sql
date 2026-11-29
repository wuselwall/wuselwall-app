begin;
select plan(46);

-- Siri und Assistenten behind the family's switch (ADR-024),
-- migrations/20261130117000_module_assistants.sql: on, switched off by a guardian (the keys
-- read as none, no key is made or revoked, no key's call runs, household B untouched), a member
-- leaving, a member deactivated and the family deleted while off (their keys are revoked as
-- with the module on), on again (the keys are back), and deleting a household while off. The module has no job.
-- Start from an empty system, whatever the database already holds (all rolled back).
delete from app.household;
delete from app.setup_token;
insert into app.setup_token (token_hash) values (encode(extensions.digest('dev-setup', 'sha256'), 'hex'));

create temp table ids (name text primary key, id uuid);
grant all on ids to public;
create temp table devs (name text primary key, usr uuid, dev uuid, hh uuid, cls text);
grant all on devs to public;
create temp table users (name text primary key, usr uuid);
grant all on users to public;
create temp table tok (name text primary key, id uuid, token text);
grant all on tok to public;

create function pg_temp.id(p_name text) returns uuid language sql as $$
  select id from ids where name = p_name
$$;
create function pg_temp.token(p_name text) returns text language sql as $$
  select token from tok where name = p_name
$$;
create function pg_temp.today() returns date language sql as $$
  select (now() at time zone 'Europe/Berlin')::date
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
-- Switches to the service role, as the Edge Functions' client would.
create function pg_temp.act_as_service() returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', '{"role":"service_role"}', true);
  perform set_config('role', 'service_role', true);
end $$;
-- The owner, as a job or a migration runs.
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

-- ---- household A: Papa (guardian, phone), Paul (adult member, phone), Emma (child) -----------
create temp table sa as
  select api.setup_household('dev-setup', 'A', 'a@example.org', 'longpassword1', 'Papa', '#111111', '123456') r;
grant all on sa to public;
insert into ids select 'hh_a', (r ->> 'household_id')::uuid from sa;
insert into ids select 'papa', (r ->> 'profile_id')::uuid from sa;
insert into users values ('paul', app.create_auth_user('paul@example.org', 'longpassword1'));
insert into app.profile (household_id, display_name, role, kind, auth_user_id)
  values (pg_temp.id('hh_a'), 'Paul', 'member', 'adult', (select usr from users where name = 'paul'));
insert into app.profile (household_id, display_name, role, kind, auth_user_id)
  values (pg_temp.id('hh_a'), 'Emma', 'member', 'child', null);
insert into ids select lower(p.display_name), p.id from app.profile p
 where p.household_id = pg_temp.id('hh_a') and p.display_name in ('Paul', 'Emma');
insert into app.device (household_id, auth_user_id, label, class, register, profile_id)
  select pg_temp.id('hh_a'), p.auth_user_id, 'A-Phone', 'personal', 'adult', p.id
    from app.profile p where p.id = pg_temp.id('papa');
insert into app.device (household_id, auth_user_id, label, class, register, profile_id)
  values (pg_temp.id('hh_a'), (select usr from users where name = 'paul'), 'Paul-Phone', 'personal',
          'adult', pg_temp.id('paul'));

-- ---- household B, made by hand (setup closes after the first household) -----------------------
insert into app.household (name) values ('B');
insert into ids select 'hh_b', id from app.household where name = 'B';
insert into users values ('b', app.create_auth_user('b@example.org', 'longpassword1'));
insert into app.profile (household_id, display_name, role, auth_user_id)
  select pg_temp.id('hh_b'), 'Bea', 'guardian', usr from users where name = 'b';
insert into ids select 'bea', p.id from app.profile p where p.display_name = 'Bea';
insert into app.device (household_id, auth_user_id, label, class, register, profile_id)
  select pg_temp.id('hh_b'), u.usr, 'B-Phone', 'personal', 'adult', pg_temp.id('bea')
    from users u where u.name = 'b';

insert into devs
  select n, d.auth_user_id, d.id, d.household_id, d.class
    from (values ('papa', 'A-Phone'), ('paul', 'Paul-Phone'), ('b', 'B-Phone')) v(n, label)
    join app.device d on d.label = v.label;

-- A chore of Papa's, for the shortcut's tick.
insert into app.task_instance (household_id, title, points, kind, due_on, opens_on, closes_on, assigned_profile_id)
  values (pg_temp.id('hh_a'), 'Müll rausbringen', 2, 'duty', pg_temp.today(), pg_temp.today(), pg_temp.today(),
          pg_temp.id('papa'));
insert into ids select 'task_papa', id from app.task_instance where title = 'Müll rausbringen';

select is((select module from app.module_table where table_name = 'shortcut_token'), 'assistants',
  'the keys'' table belongs to the module');

-- ---- on: nothing changes --------------------------------------------------------------------
reset role;
select pg_temp.act_as_dev('papa');
insert into tok (name, id, token)
  select 'papa', (r ->> 'id')::uuid, r ->> 'token' from (select api.shortcut_token_create(null, null, 'iPhone') r) s;
insert into tok (name, id, token)
  select 'papa_ai', (r ->> 'id')::uuid, r ->> 'token' from (select api.assistant_key_create(null, null, 'Claude') r) s;
insert into tok (name, id, token)
  select 'paul', (r ->> 'id')::uuid, r ->> 'token'
    from (select api.shortcut_token_create(null, pg_temp.id('paul'), 'Paul-iPhone') r) s;
insert into tok (name, id, token)
  select 'emma', (r ->> 'id')::uuid, r ->> 'token'
    from (select api.shortcut_token_create(null, pg_temp.id('emma'), 'Emma-iPad') r) s;
select is((select count(*)::int from api.shortcut_tokens), 4, 'on: the family reads its keys');
reset role;
select pg_temp.act_as_dev('b');
insert into tok (name, id, token)
  select 'bea', (r ->> 'id')::uuid, r ->> 'token' from (select api.shortcut_token_create(null, null, 'B-iPhone') r) s;

reset role;
select pg_temp.act_as_service();
select is(pg_temp.error_hint(format($$ select api.shortcut_context(%L, '{}', null, 1) $$, pg_temp.token('papa'))),
  'no error', 'on: a shortcut reads');
select is(pg_temp.error_hint(format($$ select api.mcp_context(%L, '{}', null, 1) $$, pg_temp.token('papa_ai'))),
  'no error', 'on: an assistant reads');
select is(api.assistants_off(pg_temp.token('papa'), 'shortcut'), null, 'on: the entry check lets a key through');

-- ---- who may switch it off ------------------------------------------------------------------
reset role;
select pg_temp.act_as_dev('paul');
select throws_like($$ select api.set_setting(null, 'module.assistants', 'false') $$, '%guardian required%',
  'a member cannot switch Siri off');
reset role;
select pg_temp.act_as_dev('papa');
select lives_ok($$ select api.set_setting(null, 'module.assistants', 'false') $$,
  'a guardian switches Siri und Assistenten off');

-- ---- off: the devices ------------------------------------------------------------------------
select is((select count(*)::int from api.shortcut_tokens), 0, 'off: the family''s devices read no key');
select throws_ok($$ select api.shortcut_token_create(null, null, 'iPad') $$, 'P0001',
  'WW-MOD-001 module assistants is switched off', 'off: no shortcut key is made');
select throws_ok($$ select api.assistant_key_create(null, null, 'Laptop') $$, 'P0001',
  'WW-MOD-001 module assistants is switched off', 'off: no assistant key is made');
select throws_ok(format($$ select api.shortcut_token_revoke(null, %L) $$, (select id from tok where name = 'papa')),
  'P0001', 'WW-MOD-001 module assistants is switched off', 'off: no key is revoked');
reset role;
select pg_temp.act_as_dev('paul');
select is((select count(*)::int from api.shortcut_tokens), 0, 'off: a member reads none either');

-- ---- off: the keys' calls ---------------------------------------------------------------------
reset role;
select pg_temp.owner();
create temp table used as select id, use_count, last_used_at from app.shortcut_token;
grant all on used to public;
create temp table loc as select locale from app.household where id = pg_temp.id('hh_a');
grant all on loc to public;
select pg_temp.act_as_service();
select is(api.assistants_off(pg_temp.token('papa'), 'shortcut'),
  (select locale from loc),
  'off: the entry check answers the household''s language for a shortcut key');
select is(api.assistants_off(pg_temp.token('papa_ai'), 'assistant'),
  (select locale from loc), 'and for an assistant key');
select is(api.assistants_off(pg_temp.token('papa'), 'assistant'), null, 'a key of the other kind is not looked at');
select is(api.assistants_off('wws_unknownunknownunknownunknown', 'shortcut'), null,
  'an unknown key is not told apart from one that works');
select is(pg_temp.error_hint(format($$ select api.shortcut_context(%L, '{}', null, 1) $$, pg_temp.token('papa'))),
  'module_off', 'off: a shortcut reads nothing');
select is(pg_temp.error_hint(format($$ select api.shortcut_shopping_add(%L, '[{"name":"Milch"}]', null, null) $$,
  pg_temp.token('papa'))), 'module_off', 'off: a shortcut adds nothing');
select is(pg_temp.error_hint(format($$ select api.shortcut_task_complete(%L, %L) $$, pg_temp.token('papa'),
  pg_temp.id('task_papa'))), 'module_off', 'off: a shortcut ticks nothing');
select is(pg_temp.error_hint(format($$ select api.mcp_context(%L, '{}', null, 1) $$, pg_temp.token('papa_ai'))),
  'module_off', 'off: an assistant reads nothing');
select is(pg_temp.error_hint(format($$ select api.mcp_propose(%L, 'timetable', '{}'::jsonb, null, null) $$,
  pg_temp.token('papa_ai'))), 'module_off', 'off: an assistant proposes nothing');
select is(pg_temp.error_hint($$ select api.shortcut_context('wws_unknownunknownunknownunknown', '{}', null, 1) $$),
  'shortcut_token_invalid', 'off: an unknown key keeps its one answer');

reset role;
select pg_temp.owner();
select is((select count(*)::int from app.shopping_item where household_id = pg_temp.id('hh_a')), 0,
  'off: nothing was added to the list');
select is((select status from app.task_instance where id = pg_temp.id('task_papa')), 'open',
  'off: the chore is still open');
select is((select count(*)::int from app.proposal where household_id = pg_temp.id('hh_a')), 0,
  'off: no proposal was stored');
select is((select count(*)::int from app.shortcut_token k join used u using (id)
            where k.use_count = u.use_count and k.last_used_at is not distinct from u.last_used_at), 5,
  'off: a refused call counts no use');
select is((select count(*)::int from app.shortcut_token where household_id = pg_temp.id('hh_a') and revoked_at is null),
  4, 'off: the keys are kept');
select pg_temp.act_as_dev('papa');
select is((select jsonb_array_length(api.household_export(null) -> 'tables' -> 'shortcut_token')), 4,
  'off: the export still carries the keys');
reset role;

-- ---- household B is untouched ------------------------------------------------------------------
select pg_temp.act_as_service();
select is(pg_temp.error_hint(format($$ select api.shortcut_context(%L, '{}', null, 1) $$, pg_temp.token('bea'))),
  'no error', 'off in A: B''s shortcut still reads');
select is(api.assistants_off(pg_temp.token('bea'), 'shortcut'), null, 'off in A: B''s key passes the entry check');
reset role;
select pg_temp.act_as_dev('b');
select is((select count(*)::int from api.shortcut_tokens), 1, 'off in A: B reads its key');

-- ---- a member leaves, another is deactivated, while off ---------------------------------------
reset role;
select pg_temp.owner();
select lives_ok($$ update app.profile set auth_user_id = null where id = pg_temp.id('paul') $$,
  'off: a member''s account can be unlinked');
select is((select count(*)::int from app.shortcut_token where profile_id = pg_temp.id('paul') and revoked_at is not null),
  1, 'off: the key of the member who left is revoked, as with the module on');
select lives_ok($$ update app.profile set active = false where id = pg_temp.id('emma') $$,
  'off: a member can be deactivated');
select is((select count(*)::int from app.shortcut_token where profile_id = pg_temp.id('emma') and revoked_at is not null),
  1, 'off: the deactivated member''s key is revoked');
select is((select count(*)::int from app.shortcut_token where profile_id = pg_temp.id('papa') and revoked_at is null),
  2, 'off: the other keys stay as they were');

-- ---- on again -------------------------------------------------------------------------------
reset role;
select pg_temp.act_as_dev('papa');
select lives_ok($$ select api.set_setting(null, 'module.assistants', 'true') $$, 'a guardian switches it on again');
select is((select count(*)::int from api.shortcut_tokens), 4, 'on again: the earlier keys are back');
select is((select count(*)::int from api.shortcut_tokens where revoked_at is not null), 2,
  'on again: the revoked ones show as revoked');
reset role;
select pg_temp.act_as_service();
select is(pg_temp.error_hint(format($$ select api.shortcut_context(%L, '{}', null, 1) $$, pg_temp.token('papa'))),
  'no error', 'on again: the shortcut reads');
select is(pg_temp.error_hint(format($$ select api.shortcut_context(%L, '{}', null, 1) $$, pg_temp.token('paul'))),
  'shortcut_token_invalid', 'on again: the key of the member who left stays revoked');

-- ---- a family deleted while off ----------------------------------------------------------------
reset role;
select pg_temp.owner();
insert into app.household_setting (household_id, key, value)
  values (pg_temp.id('hh_b'), 'module.assistants', 'false'::jsonb);
select lives_ok($$ update app.household set deleted_at = now() where id = pg_temp.id('hh_b') $$,
  'off: a family can be deleted');
select is((select count(*)::int from app.shortcut_token where household_id = pg_temp.id('hh_b') and revoked_at is not null),
  1, 'off: the deleted family''s key is revoked');
select lives_ok($$ update app.household set deleted_at = null where id = pg_temp.id('hh_b') $$,
  'and restored');
delete from app.household_setting where household_id = pg_temp.id('hh_b') and key = 'module.assistants';
select pg_temp.act_as_service();
select is(pg_temp.error_hint(format($$ select api.shortcut_context(%L, '{}', null, 1) $$, pg_temp.token('bea'))),
  'shortcut_token_invalid', 'a restored family''s key stays revoked after switching on');
reset role;
select pg_temp.act_as_dev('papa');
select api.set_setting(null, 'module.assistants', 'false');
reset role;
select pg_temp.owner();
select lives_ok($$ delete from app.household where id = pg_temp.id('hh_a') $$,
  'a household with its keys and the module off can be deleted for good');

select * from finish();
rollback;
