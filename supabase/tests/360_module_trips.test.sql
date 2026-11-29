begin;
select plan(58);

-- Trips under their switch (ADR-024, issue #350), migrations/20261130114000_module_trips.sql:
-- on, nothing changes; switched off by a guardian, the household's devices read no trip and every
-- trip write is refused with WW-MOD-001, while the trip's calendar entry stays in the calendar,
-- read-only; another household is untouched; on again, everything is back; a household and a
-- child go while trips is off. Start from an empty system, whatever the database already holds
-- (all rolled back).
delete from app.household;
delete from app.setup_token;
insert into app.setup_token (token_hash) values (encode(extensions.digest('dev-setup', 'sha256'), 'hex'));

create temp table ids (name text primary key, id uuid);
grant all on ids to public;
create temp table devs (name text primary key, usr uuid, dev uuid, hh uuid);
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
    'household_id', d.hh, 'device_id', d.dev, 'device_class', 'personal')::text, true);
  perform set_config('role', 'authenticated', true);
end $$;

-- The owner without a request, as a job or the export runs.
create function pg_temp.owner() returns void language plpgsql as $$
begin
  perform set_config('role', 'postgres', true);
  perform set_config('request.jwt.claims', '', true);
end $$;

-- Runs p_sql (one select that answers a jsonb) as device p_dev.
create function pg_temp.call(p_dev text, p_sql text) returns jsonb language plpgsql as $$
declare r jsonb;
begin
  perform pg_temp.act_as_dev(p_dev);
  execute p_sql into r;
  perform pg_temp.owner();
  return r;
end $$;

-- The hint of the error p_sql raises as device p_dev, or 'no error'.
create function pg_temp.hint(p_dev text, p_sql text) returns text language plpgsql as $$
declare v_hint text;
begin
  perform pg_temp.act_as_dev(p_dev);
  begin
    execute p_sql;
    v_hint := 'no error';
  exception when others then
    get stacked diagnostics v_hint = pg_exception_hint;
  end;
  perform pg_temp.owner();
  return v_hint;
end $$;

-- What device p_dev reads of p_view (a count).
create function pg_temp.reads(p_dev text, p_view text) returns int language plpgsql as $$
declare n int;
begin
  perform pg_temp.act_as_dev(p_dev);
  execute format('select count(*)::int from api.%I', p_view) into n;
  perform pg_temp.owner();
  return n;
end $$;

-- Keeps the id an answer names under p_name.
create function pg_temp.reg(p_name text, p_result jsonb) returns jsonb language plpgsql as $$
begin
  insert into ids values (p_name, (p_result ->> 'id')::uuid) on conflict (name) do update set id = excluded.id;
  return p_result;
end $$;

-- The trip's live calendar entry.
create function pg_temp.eid(p_trip text) returns uuid language sql as $$
  select e.id from app.event e where e.trip_id = pg_temp.id(p_trip) and e.deleted_at is null
$$;

-- What the trips of a household hold, for "the data is kept".
create function pg_temp.rows(p_hh text) returns text language sql as $$
  select (select count(*) from app.trip where household_id = pg_temp.id(p_hh))::text || '/'
      || (select count(*) from app.trip_member where household_id = pg_temp.id(p_hh)) || '/'
      || (select count(*) from app.trip_entry where household_id = pg_temp.id(p_hh)) || '/'
      || (select count(*) from app.trip_combo where household_id = pg_temp.id(p_hh)) || '/'
      || (select count(*) from app.trip_combo_entry where household_id = pg_temp.id(p_hh)) || '/'
      || (select count(*) from app.trip_check where household_id = pg_temp.id(p_hh)) || '/'
      || (select count(*) from app.trip_home where household_id = pg_temp.id(p_hh))
$$;

-- ---- household A (Papa, a guardian, and a child) and household B (Bea) ------------------------------
create temp table sa as
  select api.setup_household('dev-setup', 'A', 'a@example.org', 'longpassword1', 'Papa', '#111111', '123456') r;
grant all on sa to public;
insert into ids select 'hh_a', (r ->> 'household_id')::uuid from sa;
insert into ids select 'papa', (r ->> 'profile_id')::uuid from sa;
insert into app.household (name) values ('B');
insert into ids select 'hh_b', id from app.household where name = 'B';
with ins as (insert into app.profile (household_id, display_name, role, auth_user_id)
  select pg_temp.id('hh_b'), 'Bea', 'guardian', app.create_auth_user('bea@example.org', 'longpassword1') returning id)
insert into ids select 'bea', id from ins;
with ins as (insert into app.profile (household_id, display_name, role, kind)
  select pg_temp.id('hh_a'), 'Kind', 'member', 'child' returning id)
insert into ids select 'kind', id from ins;
with ins as (insert into app.device (household_id, auth_user_id, label, class, register, profile_id)
  select p.household_id, p.auth_user_id, 'Papa-Phone', 'personal', 'adult', p.id from app.profile p
   where p.id = pg_temp.id('papa') returning id, auth_user_id, household_id)
insert into devs select 'papa', auth_user_id, id, household_id from ins;
with ins as (insert into app.device (household_id, auth_user_id, label, class, register, profile_id)
  select p.household_id, p.auth_user_id, 'Bea-Phone', 'personal', 'adult', p.id from app.profile p
   where p.id = pg_temp.id('bea') returning id, auth_user_id, household_id)
insert into devs select 'bea', auth_user_id, id, household_id from ins;

-- ---- 1. on: the tables are the module's, and everything works as before ---------------------------------
select is((select string_agg(table_name, ',' order by table_name) from app.module_table where module = 'trips'),
  'trip,trip_check,trip_combo,trip_combo_entry,trip_entry,trip_home,trip_member',
  'the seven trip tables are under the switch');
select is((select count(*)::int from app.module_table where table_name = 'event'), 0,
  'the calendar''s events are not: a trip''s entry is core''s');

select pg_temp.reg('meer', pg_temp.call('papa', format(
  $$ select api.trip_save(null, '{"title": "Meer", "stage": "fixed", "starts_on": "2027-07-01", "ends_on": "2027-07-10", "member_ids": ["%s", "%s"]}'::jsonb) $$,
  pg_temp.id('papa'), pg_temp.id('kind'))));
select pg_temp.reg('berge', pg_temp.call('papa',
  $$ select api.trip_save(null, '{"title": "Berge", "stage": "idea"}'::jsonb) $$));
select pg_temp.reg('zug', pg_temp.call('papa', format(
  $$ select api.trip_entry_save(null, '{"trip_id": "%s", "kind": "transport", "mode": "train", "title": "Zug"}'::jsonb) $$,
  pg_temp.id('meer'))));
select pg_temp.reg('combo', pg_temp.call('papa', format(
  $$ select api.trip_combo_save(null, '{"trip_id": "%s", "name": "Mit dem Zug", "entry_ids": ["%s"]}'::jsonb) $$,
  pg_temp.id('meer'), pg_temp.id('zug'))));
select pg_temp.reg('sonnencreme', pg_temp.call('papa', format(
  $$ select api.trip_check_save(null, '{"trip_id": "%s", "kind": "pack", "title": "Sonnencreme"}'::jsonb) $$,
  pg_temp.id('meer'))));
select pg_temp.reg('badehose', pg_temp.call('papa', format(
  $$ select api.trip_check_save(null, '{"trip_id": "%s", "kind": "pack", "title": "Badehose", "profile_id": "%s"}'::jsonb) $$,
  pg_temp.id('meer'), pg_temp.id('kind'))));
select is(pg_temp.hint('papa', format($$ select api.trip_check_tick(null, '%s', true) $$, pg_temp.id('sonnencreme'))), 'no error',
  'on: a check is ticked');
select is(pg_temp.hint('papa', $$ select api.trip_home_set(null, '{"name": "Zuhause", "lat": 47.37, "lon": 8.54}'::jsonb) $$), 'no error',
  'on: the home place is set');
select pg_temp.reg('b_trip', pg_temp.call('bea', $$ select api.trip_save(null, '{"title": "Insel", "stage": "idea"}'::jsonb) $$));

select is(pg_temp.rows('hh_a'), '2/2/1/1/1/2/1', 'on: the trip functions write as before');
select is(pg_temp.reads('papa', 'trips'), 2, 'on: the trips read');
select is(pg_temp.reads('papa', 'trip_entries') + pg_temp.reads('papa', 'trip_combos')
          + pg_temp.reads('papa', 'trip_checks') + pg_temp.reads('papa', 'trip_home'), 5,
  'on: and their entries, combinations, checks and home place');
select isnt(pg_temp.eid('meer'), null, 'on: the fixed trip has its calendar entry');

-- ---- 2. a guardian switches trips off -------------------------------------------------------------------
select is(pg_temp.hint('papa', $$ select api.set_setting(null, 'module.trips', 'false') $$), 'no error',
  'a guardian switches Reisen off');

select is(pg_temp.reads('papa', 'trips'), 0, 'off: api.trips reads nothing');
select is(pg_temp.reads('papa', 'trip_entries'), 0, 'off: api.trip_entries reads nothing');
select is(pg_temp.reads('papa', 'trip_combos'), 0, 'off: api.trip_combos reads nothing');
select is(pg_temp.reads('papa', 'trip_checks'), 0, 'off: api.trip_checks reads nothing');
select is(pg_temp.reads('papa', 'trip_home'), 0, 'off: api.trip_home reads nothing');

-- Each kind of write.
select is(pg_temp.hint('papa', $$ select api.trip_save(null, '{"title": "Neu"}'::jsonb) $$), 'module_off',
  'off: a new trip is refused');
select is(pg_temp.hint('papa', format($$ select api.trip_save(null, '{"id": "%s", "title": "Meer 2"}'::jsonb) $$, pg_temp.id('meer'))),
  'module_off', 'off: a trip is not changed');
select is(pg_temp.hint('papa', format($$ select api.trip_delete(null, '%s') $$, pg_temp.id('berge'))), 'module_off',
  'off: nor deleted');
select is(pg_temp.hint('papa', format($$ select api.trip_entry_save(null, '{"trip_id": "%s", "kind": "note", "title": "Notiz"}'::jsonb) $$, pg_temp.id('meer'))),
  'module_off', 'off: an entry is refused');
select is(pg_temp.hint('papa', format($$ select api.trip_entry_save(null, '{"id": "%s", "title": "Nachtzug"}'::jsonb) $$, pg_temp.id('zug'))),
  'module_off', 'off: an entry is not changed');
select is(pg_temp.hint('papa', format($$ select api.trip_entry_copy(null, '%s') $$, pg_temp.id('zug'))), 'module_off',
  'off: nor copied');
select is(pg_temp.hint('papa', format($$ select api.trip_entry_delete(null, '%s') $$, pg_temp.id('zug'))), 'module_off',
  'off: nor deleted');
select is(pg_temp.hint('papa', format($$ select api.trip_entries_import(null, '%s', '[{"source_uid": "a@b", "kind": "stay", "title": "Hotel"}]'::jsonb) $$, pg_temp.id('meer'))),
  'module_off', 'off: a booking''s calendar file goes into no trip');
select is(pg_temp.hint('papa', format($$ select api.trip_combo_save(null, '{"trip_id": "%s", "name": "Neu"}'::jsonb) $$, pg_temp.id('meer'))),
  'module_off', 'off: a combination is refused');
select is(pg_temp.hint('papa', format($$ select api.trip_combo_choose(null, '%s', true) $$, pg_temp.id('combo'))), 'module_off',
  'off: nor taken');
select is(pg_temp.hint('papa', format($$ select api.trip_combo_delete(null, '%s') $$, pg_temp.id('combo'))), 'module_off',
  'off: nor deleted');
select is(pg_temp.hint('papa', format($$ select api.trip_check_save(null, '{"trip_id": "%s", "kind": "todo", "title": "Pass"}'::jsonb) $$, pg_temp.id('meer'))),
  'module_off', 'off: a check is refused');
select is(pg_temp.hint('papa', format($$ select api.trip_checks_add(null, '%s', '[{"kind": "pack", "title": "Hut"}]'::jsonb) $$, pg_temp.id('meer'))),
  'module_off', 'off: the starter list too');
select is(pg_temp.hint('papa', format($$ select api.trip_checks_copy(null, '%s', '%s') $$, pg_temp.id('meer'), pg_temp.id('berge'))),
  'module_off', 'off: checks are not copied');
select is(pg_temp.hint('papa', format($$ select api.trip_check_tick(null, '%s', false) $$, pg_temp.id('sonnencreme'))), 'module_off',
  'off: nor ticked');
select is(pg_temp.hint('papa', format($$ select api.trip_check_delete(null, '%s') $$, pg_temp.id('badehose'))), 'module_off',
  'off: nor deleted');
select is(pg_temp.hint('papa', $$ select api.trip_home_set(null, '{"name": "Neu", "lat": 46.0, "lon": 7.0}'::jsonb) $$), 'module_off',
  'off: the home place is not set');
select is(pg_temp.hint('papa', $$ select api.trip_home_set(null, null) $$), 'module_off', 'off: nor forgotten');

-- The calendar entry stays, read-only.
select pg_temp.act_as_dev('papa');
select is((select trip_id from api.events where id = pg_temp.eid('meer')), pg_temp.id('meer'),
  'off: the trip''s entry stays in the calendar');
select pg_temp.owner();
select is(pg_temp.hint('papa', format($$ select api.event_save(null, '{"id": "%s", "title": "Umbenannt", "kind": "appointment", "is_all_day": true, "start_date": "2027-07-01", "end_date": "2027-07-10"}'::jsonb) $$, pg_temp.eid('meer'))),
  'trip_event', 'off: it is still changed only in the trip');
select is(pg_temp.hint('papa', format($$ select api.event_delete(null, '%s') $$, pg_temp.eid('meer'))), 'trip_event',
  'off: and not deleted from the calendar');
select is(pg_temp.hint('papa', $$ select api.event_save(null, '{"title": "Zahnarzt", "kind": "appointment", "is_all_day": true, "start_date": "2027-03-01", "end_date": "2027-03-01"}'::jsonb) $$),
  'no error', 'off: the calendar itself works as before');

-- What is kept, and who else is touched.
select is(pg_temp.rows('hh_a'), '2/2/1/1/1/2/1', 'off: the data is kept');
select is(jsonb_array_length(app.export_page(pg_temp.id('hh_a'), 'trip', null, null) -> 'rows'), 2,
  'off: the export still carries the trips');
select throws_ok(format($$ insert into app.trip (household_id, title, stage, currency) values (%L, 'Job', 'idea', 'EUR') $$, pg_temp.id('hh_a')),
  'P0001', 'WW-MOD-001 module trips is switched off', 'off: a write for this household by the owner is refused too');
select is(pg_temp.reads('bea', 'trips'), 1, 'off in A: household B reads its trip');
select is(pg_temp.hint('bea', format($$ select api.trip_save(null, '{"id": "%s", "title": "Insel 2"}'::jsonb) $$, pg_temp.id('b_trip'))),
  'no error', 'off in A: household B still writes');
select is(pg_temp.hint('bea', $$ select api.trip_home_set(null, '{"name": "B", "lat": 46.0, "lon": 7.0}'::jsonb) $$), 'no error',
  'off in A: and sets its home place');
select is((select title from app.trip where id = pg_temp.id('b_trip')), 'Insel 2', 'off in A: B''s change is stored');

-- A child leaves while trips is off: its memberships and its own packing go along.
select lives_ok(format($$ delete from app.profile where id = %L $$, pg_temp.id('kind')),
  'off: a child with trip memberships and packing can be deleted');
select is(pg_temp.rows('hh_a'), '2/1/1/1/1/1/1', 'off: its membership and its packing went along');
-- (The trip's calendar entry lost the child as an attendee with the profile, as any event does.)
select is((select count(*)::int from app.event_attendee where event_id = pg_temp.eid('meer')), 1,
  'off: the calendar entry keeps the other traveller');

-- ---- 3. on again -----------------------------------------------------------------------------------------
select is(pg_temp.hint('papa', $$ select api.set_setting(null, 'module.trips', 'true') $$), 'no error',
  'a guardian switches Reisen on again');
select is(pg_temp.reads('papa', 'trips'), 2, 'on again: the trips are back');
select is(pg_temp.reads('papa', 'trip_entries') + pg_temp.reads('papa', 'trip_combos')
          + pg_temp.reads('papa', 'trip_checks') + pg_temp.reads('papa', 'trip_home'), 4,
  'on again: with their entries, combinations, checks and home place');
select pg_temp.act_as_dev('papa');
select ok((select done_at is not null from api.trip_checks where id = pg_temp.id('sonnencreme')),
  'on again: a tick is kept');
select is((select event_id from api.trips where id = pg_temp.id('meer')), pg_temp.eid('meer'),
  'on again: the trip finds its calendar entry');
select pg_temp.owner();
select is(pg_temp.hint('papa', format($$ select api.trip_save(null, '{"id": "%s", "title": "Meer 2"}'::jsonb) $$, pg_temp.id('meer'))),
  'no error', 'on again: a trip is changed');
select is((select title from app.event where id = pg_temp.eid('meer')), 'Meer 2', 'on again: and its calendar entry follows');
select is(pg_temp.hint('papa', format($$ select api.trip_check_tick(null, '%s', false) $$, pg_temp.id('sonnencreme'))), 'no error',
  'on again: a check is ticked');

-- ---- 4. a household with trips off is deleted with everything ---------------------------------------------
select is(pg_temp.hint('papa', $$ select api.set_setting(null, 'module.trips', 'false') $$), 'no error',
  'switched off once more');
select lives_ok(format($$ delete from app.household where id = %L $$, pg_temp.id('hh_a')),
  'a household with trips off can be deleted');
select is((select count(*)::int from app.trip where household_id = pg_temp.id('hh_a'))
          + (select count(*)::int from app.trip_home where household_id = pg_temp.id('hh_a')), 0,
  'its trips and home place went with it');
select is(pg_temp.rows('hh_b'), '1/0/0/0/0/0/1', 'household B keeps its trip and home place');

select * from finish();
rollback;
