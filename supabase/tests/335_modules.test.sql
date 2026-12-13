begin;
select plan(27);

-- Modules (ADR-024), migrations/20261130100000_modules.sql: the switches, who may change them,
-- and what a guarded table does while its module is off. The guard is tried on a table of this
-- test, so the file does not depend on which module guards what.
-- Start from an empty system, whatever the database already holds (all rolled back).
delete from app.household;
delete from app.setup_token;
insert into app.setup_token (token_hash) values (encode(extensions.digest('dev-setup', 'sha256'), 'hex'));

create function pg_temp.act_as(p_sub uuid, p_claims jsonb) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims',
    (jsonb_build_object('sub', p_sub, 'role', 'authenticated') || p_claims)::text, true);
  perform set_config('role', 'authenticated', true);
end $$;
-- The owner inside a device's request, as a security definer function of api runs.
create function pg_temp.definer() returns void language plpgsql as $$
begin
  perform set_config('role', 'postgres', true);
end $$;
create function pg_temp.owner() returns void language plpgsql as $$
begin
  perform set_config('role', 'postgres', true);
  perform set_config('request.jwt.claims', '', true);
end $$;

-- ---- the catalogue ------------------------------------------------------------------------
select is((select count(*)::int from app.setting_definition where key like 'module.%'), 10,
  'ten modules have a switch');
select is((select count(*)::int from app.setting_definition
            where key like 'module.%' and (scope <> 'household' or type <> 'boolean' or default_value <> 'true' or self_service)),
  2, 'each is a household switch, on by default (but pocket money and photos, which came later and start off), not for a member to change alone');
select ok((api.server_info() -> 'features') ? 'modules', 'the server announces modules');

-- ---- two households: A with a guardian's phone and a child's phone, B by hand ----------------
create temp table a as select api.setup_household('dev-setup', 'A', 'a@example.org', 'longpassword1', 'Papa', '#111111', '123456') r;
grant all on a to public;
insert into app.device (household_id, auth_user_id, label, class, register, profile_id)
  select (r ->> 'household_id')::uuid, p.auth_user_id, 'Papa-Phone', 'personal', 'adult', p.id
    from a join app.profile p on p.id = (a.r ->> 'profile_id')::uuid;
create temp table kid_user as select app.create_auth_user('kid@example.org', 'longpassword1') usr;
grant all on kid_user to public;
insert into app.profile (household_id, display_name, role, auth_user_id)
  select (r ->> 'household_id')::uuid, 'Kind', 'member', (select usr from kid_user) from a;
insert into app.device (household_id, auth_user_id, label, class, register, profile_id)
  select (r ->> 'household_id')::uuid, (select usr from kid_user), 'Kind-Phone', 'personal', 'kid',
         (select id from app.profile where display_name = 'Kind') from a;
insert into app.household (name) values ('B');
create temp table hh as
  select (select (r ->> 'household_id')::uuid from a) as a, (select id from app.household where name = 'B') as b;
grant all on hh to public;
create temp table who as
  select (select auth_user_id from app.profile where id = (a.r ->> 'profile_id')::uuid) as usr,
         (select id from app.device where label = 'Papa-Phone') as dev,
         (select usr from kid_user) as kid_usr,
         (select id from app.device where label = 'Kind-Phone') as kid_dev
    from a;
grant all on who to public;

create function pg_temp.as_a() returns void language plpgsql as $$
begin
  perform pg_temp.act_as((select usr from who), jsonb_build_object(
    'household_id', (select a from hh), 'device_id', (select dev from who), 'device_class', 'personal'));
end $$;
create function pg_temp.as_kid() returns void language plpgsql as $$
begin
  perform pg_temp.act_as((select kid_usr from who), jsonb_build_object(
    'household_id', (select a from hh), 'device_id', (select kid_dev from who), 'device_class', 'personal'));
end $$;

-- ---- a guarded table ----------------------------------------------------------------------
create table app.module_probe (
  id           uuid primary key default gen_random_uuid(),
  household_id uuid not null references app.household on delete cascade,
  note         text,
  created_by_profile_id uuid references app.profile on delete set null
);
alter table app.module_probe enable row level security;
alter table app.module_probe force row level security;
create policy probe_all on app.module_probe for all to authenticated
  using (household_id = app.jwt_household()) with check (household_id = app.jwt_household());
grant select, insert, update, delete on app.module_probe to authenticated;
select lives_ok($$ select app.module_guard('app.module_probe', 'tasks') $$, 'a table is put under a module');
select is((select module from app.module_table where table_name = 'module_probe'), 'tasks', 'and listed as the module''s');
select throws_ok($$ select app.module_guard('app.module_probe', 'nonsense') $$, 'no module nonsense',
  'an unknown module guards nothing');

-- ---- on: nothing changes ------------------------------------------------------------------
select pg_temp.as_a();
select ok(app.module_on('tasks'), 'a module is on by default');
select lives_ok($$ insert into app.module_probe (household_id, note) select a, 'one' from hh $$, 'on: a write passes');
select is((select count(*)::int from app.module_probe), 1, 'on: the row reads');
select pg_temp.definer();
select lives_ok($$ select app.require_module('tasks') $$, 'on: require_module passes');
select pg_temp.as_a();

-- ---- who may switch -----------------------------------------------------------------------
select pg_temp.as_kid();
select throws_like($$ select api.set_setting(null, 'module.tasks', 'false') $$, '%guardian required%',
  'a child cannot switch a module off');
select pg_temp.as_a();
select lives_ok($$ select api.set_setting(null, 'module.tasks', 'false') $$,
  'a guardian switches Ämtli off');

-- ---- off ----------------------------------------------------------------------------------
select ok(not app.module_on('tasks'), 'off: module_on says so');
select ok(app.module_on('shopping'), 'off: the other modules stay on');
select is((select count(*)::int from app.module_probe), 0, 'off: the household''s devices read nothing');
select throws_ok($$ insert into app.module_probe (household_id, note) select a, 'two' from hh $$, 'P0001',
  'WW-MOD-001 module tasks is switched off', 'off: an insert is refused');
select pg_temp.definer();
select throws_ok($$ select app.require_module('tasks') $$, 'P0001', 'WW-MOD-001 module tasks is switched off',
  'off: require_module refuses');

select pg_temp.owner();
select is((select count(*)::int from app.module_probe), 1, 'off: the data is kept');
select throws_ok($$ insert into app.module_probe (household_id, note) select a, 'job' from hh $$, 'P0001',
  'WW-MOD-001 module tasks is switched off', 'off: a job''s write for this household is refused too');
select lives_ok($$ insert into app.module_probe (household_id, note) select b, 'other' from hh $$,
  'off in A: household B is untouched');
select ok(app.module_on((select b from hh), 'tasks') and not app.module_on((select a from hh), 'tasks'),
  'the switch is per household');

-- ---- on again -----------------------------------------------------------------------------
select pg_temp.as_a();
select lives_ok($$ select api.set_setting(null, 'module.tasks', 'true') $$, 'a guardian switches it on again');
select is((select note from app.module_probe), 'one', 'on again: the earlier row is back');

-- ---- removing a member clears their name from the rows even while off ----------------------
select pg_temp.owner();
insert into app.profile (household_id, display_name, role) select a, 'Gast', 'member' from hh;
update app.module_probe set created_by_profile_id = (select id from app.profile where display_name = 'Gast')
  where note = 'one';
insert into app.household_setting (household_id, key, value) select a, 'module.tasks', 'false'::jsonb from hh
  on conflict on constraint household_setting_scope_key do update set value = excluded.value;
select throws_ok($$ update app.module_probe set note = 'changed' where note = 'one' $$, 'P0001',
  'WW-MOD-001 module tasks is switched off', 'off: a direct update is still refused');
select lives_ok($$ delete from app.profile where display_name = 'Gast' $$,
  'off: a member named on a row can be removed');
select is((select created_by_profile_id from app.module_probe where note = 'one'), null,
  'and the row no longer names them');

-- ---- deleting the household takes the rows along even while off ---------------------------
select pg_temp.owner();
insert into app.household_setting (household_id, key, value) select b, 'module.tasks', 'false'::jsonb from hh;
select lives_ok($$ delete from app.household where id = (select b from hh) $$, 'a household with a module off can be deleted');

select * from finish();
rollback;
