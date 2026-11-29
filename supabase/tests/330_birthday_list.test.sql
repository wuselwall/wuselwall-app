begin;
select plan(108);

-- The birthday list (specs/27), migrations/20261129110000_birthday_list.sql: the table and its view,
-- who may save and delete, the refusals, the audit, the export, the setting and the announcement.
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
create temp table snaps (name text primary key, v text);
grant all on snaps to public;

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

-- Saves a birthday as device p_dev (acting p_actor on a shared device or the wall) and keeps its id
-- under p_name. Answers the function's result.
create function pg_temp.save(p_name text, p_dev text, p_actor text, p_id text, p_entry text,
  p_month int, p_day int, p_year int, p_countdown boolean) returns jsonb language plpgsql as $$
declare r jsonb;
begin
  perform pg_temp.act_as_dev(p_dev);
  r := api.birthday_entry_save(pg_temp.id(p_actor), pg_temp.id(p_id), p_entry, p_month, p_day, p_year, p_countdown);
  reset role;
  if p_name is not null then
    insert into ids values (p_name, (r ->> 'id')::uuid) on conflict (name) do update set id = excluded.id;
  end if;
  return r;
end $$;

-- The SQLSTATE and hint of the error p_sql raises as device p_dev, or 'no error'.
create function pg_temp.hint(p_dev text, p_sql text) returns text language plpgsql as $$
declare v_state text; v_hint text;
begin
  perform pg_temp.act_as_dev(p_dev);
  begin
    execute p_sql;
    v_state := 'no error';
  exception when others then
    get stacked diagnostics v_state = returned_sqlstate, v_hint = pg_exception_hint;
    v_state := v_state || '/' || coalesce(v_hint, '');
  end;
  reset role;
  return v_state;
end $$;

-- The SQLSTATE and hint of saving, as p_dev.
create function pg_temp.bad(p_dev text, p_actor text, p_id text, p_entry text, p_month int, p_day int,
  p_year int, p_countdown boolean default null) returns text language sql as $$
  select pg_temp.hint(p_dev, format('select api.birthday_entry_save(%L, %L, %L, %L, %L, %L, %L)',
    pg_temp.id(p_actor), pg_temp.id(p_id), p_entry, p_month, p_day, p_year, p_countdown))
$$;

-- The SQLSTATE of the error p_sql raises (as the current role), or 'ok'.
create function pg_temp.state(p_sql text) returns text language plpgsql as $$
begin
  execute p_sql;
  return 'ok';
exception when others then
  return sqlstate;
end $$;

create function pg_temp.snap() returns text language sql as $$
  select (select count(*) from app.birthday_entry)::text || '/' || (select count(*) from app.audit_log)
      || '/' || (select coalesce(string_agg(name || '@' || month || '-' || day || ':' || coalesce(birth_year::text, '-')
                                            || ':' || coalesce(countdown::text, '-'), ',' order by id), '')
                   from app.birthday_entry)
$$;

-- One entry's fields as text, for comparing.
create function pg_temp.entry(p_name text) returns text language sql as $$
  select name || '|' || month || '|' || day || '|' || coalesce(birth_year::text, 'null') || '|'
         || coalesce(countdown::text, 'null') from app.birthday_entry where id = pg_temp.id(p_name)
$$;

-- ---- household A: Papa (guardian), Opa (an adult member), two children, a child who left;
-- ---- household B: Bea and her child --------------------------------------------------------------------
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
with ins as (insert into app.profile (household_id, display_name, role, kind)
  select pg_temp.id('hh_a'), 'Kind2', 'member', 'child' returning id)
insert into ids select 'kind2', id from ins;
with ins as (insert into app.profile (household_id, display_name, role, kind, active)
  select pg_temp.id('hh_a'), 'Ex', 'member', 'child', false returning id)
insert into ids select 'ex', id from ins;
with ins as (insert into app.profile (household_id, display_name, role, kind)
  select pg_temp.id('hh_b'), 'BKind', 'member', 'child' returning id)
insert into ids select 'bkind', id from ins;

select pg_temp.add_dev('papa', 'papa', 'hh_a', 'papa', 'personal', 'adult');
select pg_temp.add_dev('bea', 'bea', 'hh_b', 'bea', 'personal', 'adult');
select pg_temp.add_dev('opa', 'opa', 'hh_a', 'opa', 'personal', 'adult');
select pg_temp.add_dev('kind', 'kind', 'hh_a', 'kind', 'personal', 'kid');
select pg_temp.add_dev('ipad', 'ipad', 'hh_a', null, 'shared', 'adult');
select pg_temp.add_dev('kiosk', 'kiosk', 'hh_a', null, 'kiosk', 'kiosk');
select pg_temp.add_dev('papa_old', 'papa_old', 'hh_a', 'papa', 'personal', 'adult', true);

-- ---- 1. The announcement and the shape -------------------------------------------------------------------
select ok(api.server_info() -> 'features' ? 'birthday-list', 'the server announces birthday-list');
select ok(api.server_info() -> 'features' ?& array['pack-items', 'trips', 'event-reminder'], 'and keeps what it announced before');
select is((select string_agg(column_name, ',' order by ordinal_position) from information_schema.columns
            where table_schema = 'api' and table_name = 'birthday_entries'),
  'id,name,month,day,birth_year,countdown,created_by_profile_id,created_at,updated_at', 'api.birthday_entries');
select ok((select relrowsecurity and relforcerowsecurity from pg_class where oid = 'app.birthday_entry'::regclass),
  'RLS is enabled and forced on app.birthday_entry');
select is((select count(*)::int from app.export_table where name = 'birthday_entry'), 1, 'the export carries the table');
select is((select default_value from app.setting_definition where key = 'rituals.countdown_birthday_list'),
  'false'::jsonb, 'the list''s countdown setting exists and is off by default');
select is((select scope || '/' || type from app.setting_definition where key = 'rituals.countdown_birthday_list'),
  'household/boolean', 'a household boolean');

-- ---- 2. Saving -------------------------------------------------------------------------------------------
select is(pg_temp.save('b1', 'papa', null, null, '  Oma Berta ', 3, 14, 1950, true) ? 'id', true,
  'a parent saves a birthday and gets its id');
select is((select name || '|' || month || '|' || day || '|' || birth_year || '|' || countdown || '|' || created_by_profile_id
             from app.birthday_entry where id = pg_temp.id('b1')),
  'Oma Berta|3|14|1950|true|' || pg_temp.id('papa'), 'trimmed, with its day, year, countdown and author');
select is(pg_temp.save('b2', 'papa', null, null, 'Onkel Max', 7, 1, null, null) ? 'id', true,
  'a birthday without a year');
select is(pg_temp.entry('b2'), 'Onkel Max|7|1|null|null', 'is kept without year and with "as the family set it"');
select is(pg_temp.save('b3', 'papa', null, null, 'Tante Lu', 12, 24, 1970, false) ? 'id', true, 'one that does not count down');
select is(pg_temp.entry('b3'), 'Tante Lu|12|24|1970|false', 'is kept as false, not as null');
select is(pg_temp.save('b4', 'opa', null, null, 'Freund Ben', 5, 5, null, true) ? 'id', true,
  'an adult who is no guardian saves one too');
select is(pg_temp.save('b5', 'ipad', 'opa', null, 'Nachbar Paul', 9, 9, 1960, null) ? 'id', true,
  'at a shared device, for the acting adult');
select is(pg_temp.save('b6', 'kiosk', 'papa', null, 'Gotti Heidi', 11, 11, null, null) ? 'id', true,
  'and on the wall, with an adult acting');
select is((select created_by_profile_id from app.birthday_entry where id = pg_temp.id('b6')), pg_temp.id('papa'),
  'by the acting adult');
select is(pg_temp.save('b7', 'papa', null, null, 'Schaltjahr', 2, 29, null, null) ? 'id', true, '29 February is a day');
select is(pg_temp.save('b8', 'papa', null, null, repeat('x', 80), 1, 1, 1900, null) ? 'id', true,
  'a name of 80 characters and the year 1900 are fine');
select is(pg_temp.save('b9', 'papa', null, null, 'Baby', 6, 6, extract(year from current_date)::int, null) ? 'id', true,
  'and so is a birth this year');

-- ---- 3. The same birthday again --------------------------------------------------------------------------
insert into snaps values ('before_again', (select count(*)::text from app.birthday_entry));
select is(pg_temp.save(null, 'papa', null, null, ' OMA berta  ', 3, 14, null, null),
  jsonb_build_object('id', pg_temp.id('b1')), 'the same name (any case, other spaces) on the same day answers the one that is there');
select is((select count(*)::text from app.birthday_entry), (select v from snaps where name = 'before_again'), 'and adds nothing');
select is(pg_temp.entry('b1'), 'Oma Berta|3|14|1950|true', 'it keeps its year and countdown when the new one has none');
select is(pg_temp.save(null, 'papa', null, null, 'Oma Berta', 3, 14, 1960, false),
  jsonb_build_object('id', pg_temp.id('b1')), 'a retried save with another year');
select is(pg_temp.entry('b1'), 'Oma Berta|3|14|1950|true', 'does not overwrite the year it already had');
select is(pg_temp.save(null, 'opa', null, null, 'onkel max', 7, 1, 1980, null),
  jsonb_build_object('id', pg_temp.id('b2')), 'the same name when the entry had no year');
select is(pg_temp.entry('b2'), 'Onkel Max|7|1|1980|null', 'gives it the year');
select is(pg_temp.save('b10', 'papa', null, null, 'Oma Berta', 3, 15, null, null) ? 'id', true, 'the same name on another day is another birthday');
select isnt(pg_temp.id('b10'), pg_temp.id('b1'), 'with an id of its own');

-- ---- 4. Changing -----------------------------------------------------------------------------------------
select is(pg_temp.save(null, 'papa', null, 'b3', 'Tante Luise', 12, 25, 1971, null),
  jsonb_build_object('id', pg_temp.id('b3')), 'a birthday is changed in place');
select is(pg_temp.entry('b3'), 'Tante Luise|12|25|1971|null', 'with its new name, day, year and countdown');
select ok((select updated_at >= created_at from app.birthday_entry where id = pg_temp.id('b3')), 'and its change time');
select is(pg_temp.save(null, 'opa', null, 'b3', 'Tante Luise', 12, 25, null, true),
  jsonb_build_object('id', pg_temp.id('b3')), 'another adult changes it too');
select is(pg_temp.entry('b3'), 'Tante Luise|12|25|null|true', 'the year can be taken away and the countdown set');
select is(pg_temp.save(null, 'papa', null, 'b10', 'oma berta', 3, 14, null, null),
  jsonb_build_object('id', pg_temp.id('b1')), 'changed into a birthday the list has, it answers that one');
select is((select count(*)::int from app.birthday_entry where id = pg_temp.id('b10')), 0, 'and the changed one is gone: one is enough');
select is(pg_temp.entry('b1'), 'Oma Berta|3|14|1950|true', 'the one that was there is as it was');
select is(pg_temp.save('b11', 'papa', null, null, 'Opa Karl', 8, 8, null, null) ? 'id', true, 'a birthday without a year');
select is(pg_temp.save('b12', 'papa', null, null, 'Karl', 8, 8, 1940, null) ? 'id', true, 'and one with a year');
select is(pg_temp.save(null, 'papa', null, 'b12', 'opa karl', 8, 8, 1940, null),
  jsonb_build_object('id', pg_temp.id('b11')), 'the second changed into the first''s name');
select is(pg_temp.entry('b11'), 'Opa Karl|8|8|1940|null', 'hands its year over');
select is((select count(*)::int from app.birthday_entry where id = pg_temp.id('b12')), 0, 'and is gone');

-- ---- 5. Who may not -------------------------------------------------------------------------------------
insert into snaps values ('adults', pg_temp.snap());
select is(pg_temp.bad('kind', null, null, 'Kind', 1, 2, null), '42501/adults_only', 'a child saves no birthday');
select is(pg_temp.bad('kind', null, 'b1', 'Oma Berta', 3, 14, 1950, true), '42501/adults_only', 'changes none');
select is(pg_temp.bad('ipad', 'kind', null, 'Kind', 1, 2, null), '42501/adults_only', 'not at a shared device with the child acting');
select is(pg_temp.bad('kiosk', 'kind', null, 'Kind', 1, 2, null), '42501/adults_only', 'nor on the wall');
select is(pg_temp.hint('kind', format('select api.birthday_entry_delete(null, %L)', pg_temp.id('b1'))), '42501/adults_only', 'and deletes none');
select is(pg_temp.hint('ipad', format('select api.birthday_entry_delete(%L, %L)', pg_temp.id('kind'), pg_temp.id('b1'))),
  '42501/adults_only', 'not at a shared device either');
select is(pg_temp.bad('ipad', null, null, 'x', 1, 2, null), '22023/actor_required', 'a shared device must say who acts');
select is(pg_temp.bad('papa_old', null, null, 'x', 1, 2, null), '42501/device_revoked', 'a revoked device writes nothing');
select is(pg_temp.snap(), (select v from snaps where name = 'adults'), 'and none of those refusals wrote anything');

-- ---- 6. What is refused ----------------------------------------------------------------------------------
select pg_temp.act_as_dev('papa');
select throws_ok(format('select api.birthday_entry_save(null, null, %L, 5, 5, null, null)', '   '),
  '22023', 'WW-BDAY-001 birthday entry invalid', 'no name raises WW-BDAY-001');
reset role;
select is(pg_temp.bad('papa', null, null, null, 5, 5, null), '22023/birthday_entry_invalid', 'a null name');
select is(pg_temp.bad('papa', null, null, repeat('x', 81), 5, 5, null), '22023/birthday_entry_invalid', 'a name of 81 characters');
select is(pg_temp.bad('papa', null, null, 'x', 13, 5, null), '22023/birthday_entry_invalid', 'month 13');
select is(pg_temp.bad('papa', null, null, 'x', 0, 5, null), '22023/birthday_entry_invalid', 'month 0');
select is(pg_temp.bad('papa', null, null, 'x', null, 5, null), '22023/birthday_entry_invalid', 'no month');
select is(pg_temp.bad('papa', null, null, 'x', 5, 0, null), '22023/birthday_entry_invalid', 'day 0');
select is(pg_temp.bad('papa', null, null, 'x', 5, 32, null), '22023/birthday_entry_invalid', 'day 32');
select is(pg_temp.bad('papa', null, null, 'x', 5, null, null), '22023/birthday_entry_invalid', 'no day');
select is(pg_temp.bad('papa', null, null, 'x', 2, 30, null), '22023/birthday_entry_invalid', '30 February');
select is(pg_temp.bad('papa', null, null, 'x', 4, 31, null), '22023/birthday_entry_invalid', '31 April');
select is(pg_temp.bad('papa', null, null, 'x', 5, 5, 1899), '22023/birthday_entry_invalid', 'a year of birth before 1900');
select is(pg_temp.bad('papa', null, null, 'x', 5, 5, extract(year from current_date)::int + 1), '22023/birthday_entry_invalid',
  'a year of birth next year');
select is(pg_temp.bad('papa', null, 'b1', 'x', 2, 30, null), '22023/birthday_entry_invalid', 'a change into an impossible day');
select is(pg_temp.bad('papa', null, 'b2', repeat(' ', 3), 7, 1, null), '22023/birthday_entry_invalid', 'a change into no name');
select is(pg_temp.snap(), (select v from snaps where name = 'adults'), 'and none of those refusals wrote anything either');
select is(pg_temp.bad('papa', null, 'bea', 'x', 5, 5, null), 'P0002/birthday_entry_not_found', 'an id that is no birthday');
select is(pg_temp.hint('papa', format('select api.birthday_entry_delete(null, %L)', pg_temp.id('bea'))),
  'P0002/birthday_entry_not_found', 'neither to delete');

-- ---- 7. Another household --------------------------------------------------------------------------------
select is(pg_temp.save('c1', 'bea', null, null, 'Bea Oma', 1, 1, 1944, null) ? 'id', true, 'another household keeps its own list');
select pg_temp.act_as_dev('bea');
select is((select string_agg(name, ',') from api.birthday_entries), 'Bea Oma', 'and reads only its own birthdays in the view');
select is((select count(*)::int from app.birthday_entry), 1, 'and in the table');
select throws_ok($$ insert into app.birthday_entry (household_id, name, month, day)
                    select household_id, 'x', 1, 1 from app.profile limit 1 $$, '42501', null, 'it writes none directly');
select throws_ok($$ delete from app.birthday_entry $$, '42501', null, 'and deletes none directly');
reset role;
select is(pg_temp.bad('bea', null, 'b1', 'Oma Berta', 3, 14, 1950, true), 'P0002/birthday_entry_not_found',
  'it cannot change a birthday of the first household');
select is(pg_temp.hint('bea', format('select api.birthday_entry_delete(null, %L)', pg_temp.id('b1'))), 'P0002/birthday_entry_not_found',
  'nor delete one');
select is(pg_temp.entry('b1'), 'Oma Berta|3|14|1950|true', 'which stays as it was');
select pg_temp.act_as_dev('papa');
select is((select count(*)::int from api.birthday_entries where name = 'Bea Oma'), 0, 'the first household reads none of the other''s');
select is((select count(*)::int from api.birthday_entries), (select count(*)::int from app.birthday_entry where household_id = pg_temp.id('hh_a')),
  'but all of its own');
reset role;
select is(pg_temp.save('c2', 'bea', null, null, 'Oma Berta', 3, 14, null, null) ? 'id', true,
  'the same name and day in the other household is its own birthday');
select isnt(pg_temp.id('c2'), pg_temp.id('b1'), 'not the first household''s');

-- ---- 8. Reading ------------------------------------------------------------------------------------------
select pg_temp.act_as_dev('kiosk');
select is((select count(*)::int from api.birthday_entries), (select count(*)::int from app.birthday_entry where household_id = pg_temp.id('hh_a')),
  'the wall reads every birthday of the household');
select pg_temp.act_as_dev('kind');
select is((select count(*)::int from api.birthday_entries where name = 'Oma Berta'), 1, 'a child reads the list too');
select throws_ok($$ delete from app.birthday_entry $$, '42501', null, 'but deletes none directly');
select pg_temp.act_as_dev('papa_old');
select is((select count(*)::int from api.birthday_entries), 0, 'a revoked device reads nothing');
reset role;
set local role anon;
select is(pg_temp.state('select count(*) from api.birthday_entries') || '/' || pg_temp.state('select count(*) from app.birthday_entry'),
  '42501/42501', 'an anonymous caller reads neither the view nor the table');
select is(pg_temp.state('select api.birthday_entry_save(null, null, ''x'', 1, 1, null, null)'), '42501', 'and may not save');
select is(pg_temp.state(format('select api.birthday_entry_delete(null, %L)', pg_temp.id('b1'))), '42501', 'nor delete');
reset role;

-- ---- 9. Deleting and the audit ---------------------------------------------------------------------------
select is(pg_temp.hint('ipad', format('select api.birthday_entry_delete(%L, %L)', pg_temp.id('opa'), pg_temp.id('b6'))), 'no error',
  'an adult deletes a birthday');
select is((select count(*)::int from app.birthday_entry where id = pg_temp.id('b6')), 0, 'which is gone');
select is((select count(*)::int from app.birthday_entry where id = pg_temp.id('b5')), 1, 'the others stay');
select is(pg_temp.hint('opa', format('select api.birthday_entry_delete(null, %L)', pg_temp.id('b6'))), 'P0002/birthday_entry_not_found',
  'a second delete finds nothing');
select is((select coalesce(string_agg(w, ','), '') from unnest(array['create', 'update', 'delete']) w
            where not exists (select 1 from app.audit_log l where l.entity_type = 'birthday_entry' and l.action = w
                               and l.household_id = pg_temp.id('hh_a'))), '',
  'every kind of write left an audit row');
select is((select diff ->> 'name' || '|' || (diff ->> 'month') || '|' || (diff ->> 'day') from app.audit_log
            where entity_type = 'birthday_entry' and action = 'create' and entity_id = pg_temp.id('b1')),
  'Oma Berta|3|14', 'the audit row of a create names the birthday');
select is((select actor_profile_id from app.audit_log where entity_type = 'birthday_entry' and action = 'create'
             and entity_id = pg_temp.id('b6')), pg_temp.id('papa'), 'and who did it, also on the wall');
select is((select diff ->> 'name' from app.audit_log where entity_type = 'birthday_entry' and action = 'delete'
             and entity_id = pg_temp.id('b6')), 'Gotti Heidi', 'a delete names what went');
select is((select actor_profile_id from app.audit_log where entity_type = 'birthday_entry' and action = 'delete'
             and entity_id = pg_temp.id('b6')), pg_temp.id('opa'), 'and who deleted it');
select is((select diff ->> 'merged_into' from app.audit_log where entity_type = 'birthday_entry' and action = 'delete'
             and entity_id = pg_temp.id('b10')), pg_temp.id('b1')::text, 'a merge audits the delete with where it went');
select is((select diff ->> 'birth_year' from app.audit_log where entity_type = 'birthday_entry' and action = 'update'
             and entity_id = pg_temp.id('b2') order by id desc limit 1), '1980', 'and the year it handed over');
select is((select count(*)::int from app.audit_log where entity_type = 'birthday_entry' and household_id = pg_temp.id('hh_b')), 2,
  'the other household''s writes are in its own audit');

-- ---- 10. At most 500 -----------------------------------------------------------------------------------
insert into app.birthday_entry (household_id, name, month, day)
  select pg_temp.id('hh_a'), 'Fill ' || n, 1, 2
    from generate_series(1, 500 - (select count(*)::int from app.birthday_entry where household_id = pg_temp.id('hh_a'))) n;
select is((select count(*)::int from app.birthday_entry where household_id = pg_temp.id('hh_a')), 500, 'the household holds 500');
select is(pg_temp.bad('papa', null, null, 'Eins zu viel', 4, 4, null), '22023/birthday_entry_invalid', 'the 501st is refused');
select is((select count(*)::int from app.birthday_entry where household_id = pg_temp.id('hh_a')), 500, 'and not added');
select is(pg_temp.save(null, 'papa', null, 'b1', 'Oma Berta', 3, 14, 1950, false),
  jsonb_build_object('id', pg_temp.id('b1')), 'changing one still works at 500');
select is(pg_temp.save(null, 'papa', null, null, 'Oma Berta', 3, 14, null, null),
  jsonb_build_object('id', pg_temp.id('b1')), 'so does saving one the list already has');
select is(pg_temp.save('c3', 'bea', null, null, 'Bea Opa', 2, 2, null, null) ? 'id', true, 'another household is not held back');
select is(pg_temp.hint('papa', format('select api.birthday_entry_delete(null, %L)', pg_temp.id('b5'))), 'no error', 'a delete makes room');
select is(pg_temp.save('b13', 'papa', null, null, 'Eins zu viel', 4, 4, null, null) ? 'id', true, 'for one more');

select * from finish();
rollback;
