begin;
select plan(66);

-- The Stundenplan behind its switch (ADR-024, issue #349),
-- migrations/20261130113000_module_school.sql: on, nothing changes; switched off by a guardian,
-- the household's devices read no school, every kind of write is refused, the functions that
-- read as the owner leave the school out, holidays (core) and the export stay, and household B
-- is untouched; on again, everything is back; a household and a member can still be deleted.
-- Start from an empty system, whatever the database already holds (all rolled back).
delete from app.household;
delete from app.setup_token;
insert into app.setup_token (token_hash) values (encode(extensions.digest('dev-setup', 'sha256'), 'hex'));

create temp table ids (name text primary key, id uuid);
grant all on ids to public;
create temp table devs (name text primary key, usr uuid, dev uuid, hh uuid, cls text);
grant all on devs to public;
create temp table tok (name text primary key, token text);
grant all on tok to public;

create function pg_temp.id(p_name text) returns uuid language sql as $$
  select id from ids where name = p_name
$$;
create function pg_temp.token(p_name text) returns text language sql as $$
  select token from tok where name = p_name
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

-- Switches to the service role, as an Edge Function's client would.
create function pg_temp.act_as_service() returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', '{"role":"service_role"}', true);
  perform set_config('role', 'service_role', true);
end $$;

-- The owner, as a job or a migration.
-- A valid proposal payload, as in 225_proposals.test.sql.
create function pg_temp.payload() returns jsonb language sql as $$
  select '{"format": "wuselwall-timetable/1", "member": "Emma", "class": "3b",
           "lessons": [{"day": "Mo", "period": 1, "subject": "Ma", "room": "R1"}]}'::jsonb
$$;

create function pg_temp.owner() returns void language plpgsql as $$
begin
  perform set_config('role', 'postgres', true);
  perform set_config('request.jwt.claims', '', true);
end $$;

-- ---- household A: Papa (guardian, personal phone) and Emma (child) ---------------------------
create temp table sa as
  select api.setup_household('dev-setup', 'A', 'a@example.org', 'longpassword1', 'Papa', '#111111', '123456') r;
grant all on sa to public;
insert into ids select 'hh_a', (r ->> 'household_id')::uuid from sa;
insert into ids select 'papa', (r ->> 'profile_id')::uuid from sa;
insert into app.profile (household_id, display_name, role, kind)
  select pg_temp.id('hh_a'), 'Emma', 'member', 'child';
insert into ids select lower(p.display_name), p.id from app.profile p
 where p.household_id = pg_temp.id('hh_a') and p.display_name = 'Emma';
insert into app.device (household_id, auth_user_id, label, class, register, profile_id)
  select pg_temp.id('hh_a'), p.auth_user_id, 'A-Phone', 'personal', 'adult', p.id
    from app.profile p where p.id = pg_temp.id('papa');
insert into devs
  select 'papa', d.auth_user_id, d.id, d.household_id, 'personal' from app.device d where d.label = 'A-Phone';

-- ---- household B, made by hand: a guardian's phone, a child, a school and a thing to bring -
insert into app.household (name) values ('B');
insert into ids select 'hh_b', id from app.household where name = 'B';
insert into ids select 'usr_b', app.create_auth_user('b@example.org', 'longpassword1');
insert into app.profile (household_id, display_name, role, auth_user_id)
  values (pg_temp.id('hh_b'), 'Bea', 'guardian', pg_temp.id('usr_b'));
insert into app.profile (household_id, display_name, role, kind)
  values (pg_temp.id('hh_b'), 'Ben', 'member', 'child');
insert into ids select lower(p.display_name), p.id from app.profile p
 where p.household_id = pg_temp.id('hh_b');
insert into app.device (household_id, auth_user_id, label, class, register, profile_id)
  values (pg_temp.id('hh_b'), pg_temp.id('usr_b'), 'B-Phone', 'personal', 'adult', pg_temp.id('bea'));
insert into devs
  select 'bea', d.auth_user_id, d.id, d.household_id, 'personal' from app.device d where d.label = 'B-Phone';
insert into app.school (household_id, name, timezone) values (pg_temp.id('hh_b'), 'Schule B', 'Europe/Berlin');
insert into app.pack_item (household_id, profile_id, on_date, title)
  values (pg_temp.id('hh_b'), pg_temp.id('ben'), current_date + 1, 'Flöte');

-- ---- A's Stundenplan, entered by Papa while the module is on --------------------------------
select pg_temp.act_as_dev('papa');
insert into ids select 'sch', (api.school_save(null, '{"name":"Grundschule am Park"}'::jsonb) ->> 'id')::uuid;
insert into ids select 'term', (api.school_term_save(null, jsonb_build_object(
  'school_id', pg_temp.id('sch'), 'name', 'Schuljahr',
  'starts_on', current_date - 30, 'ends_on', current_date + 150, 'is_current', true)) ->> 'id')::uuid;
insert into ids select 'subj', (api.subject_save(null,
  '{"name":"Töpfern","short_name":"Tö","tint":"stone"}'::jsonb) ->> 'id')::uuid;
insert into ids select 'unused', (api.subject_save(null,
  '{"name":"Schach","short_name":"Sch","tint":"leaf"}'::jsonb) ->> 'id')::uuid;
insert into ids select 'tt', (api.timetable_save(null, jsonb_build_object(
  'profile_id', pg_temp.id('emma'), 'school_id', pg_temp.id('sch'), 'term_id', pg_temp.id('term'))) ->> 'id')::uuid;
select api.timetable_lessons_set(null, pg_temp.id('tt'), (
  select jsonb_agg(jsonb_build_object('weekday', d, 'period_index', 1, 'subject_id', pg_temp.id('subj')))
    from generate_series(1, 5) d));
insert into ids select 'ex', (api.timetable_exception_save(null, jsonb_build_object(
  'timetable_id', pg_temp.id('tt'), 'on_date', current_date + 1, 'period_index', 1,
  'kind', 'cancelled')) ->> 'id')::uuid;
insert into ids select 'pack', (api.pack_item_save(null, null, pg_temp.id('emma'), current_date + 1,
  'Turnbeutel') ->> 'id')::uuid;
insert into ids select 'holiday', (api.school_holiday_save(null, jsonb_build_object(
  'name', 'Herbstferien', 'starts_on', current_date + 10, 'ends_on', current_date + 20,
  'kind', 'holiday')) ->> 'id')::uuid;
insert into tok select 'feed', api.feed_token_create(null, 'Schule', '{"school":"lessons"}'::jsonb) ->> 'token';
insert into tok select 'sc', api.shortcut_token_create(null, null, 'iPhone') ->> 'token';
insert into tok select 'mcp', api.assistant_key_create(null, null, 'Claude') ->> 'token';

-- A second thing to bring and a second changed lesson for Emma, and an assistant's proposal.
insert into ids select 'pack2', (api.pack_item_save(null, null, pg_temp.id('emma'), current_date + 2,
  'Zettel') ->> 'id')::uuid;
select api.timetable_exception_save(null, jsonb_build_object(
  'timetable_id', pg_temp.id('tt'), 'on_date', current_date + 2, 'period_index', 1, 'kind', 'cancelled'));
select pg_temp.act_as_service();
insert into ids select 'prop', (api.mcp_propose(pg_temp.token('mcp'), 'timetable', pg_temp.payload()) ->> 'id')::uuid;

-- ---- the guard is in place ------------------------------------------------------------------
select pg_temp.owner();
select is((select array_agg(table_name order by table_name) from app.module_table where module = 'school'),
  array['pack_item', 'proposal', 'school', 'school_period', 'school_term', 'subject', 'timetable',
        'timetable_exception', 'timetable_lesson']::text[],
  'the module''s nine tables are under its switch');
select ok(not exists (select 1 from app.module_table where table_name in ('school_holiday', 'timetable_scan_attempt')),
  'the holidays (core) and the scan''s rate limit are not');

-- ---- on: nothing changes --------------------------------------------------------------------
select pg_temp.act_as_dev('papa');
select is((select count(*)::int from api.schools), 1, 'on: the school reads');
select is((select count(*)::int from api.timetable_lessons), 5, 'on: the lessons read');
select is((select count(*)::int from api.timetable_exceptions), 2, 'on: the changed lessons read');
select is((select count(*)::int from api.pack_items), 2, 'on: the things to bring read');
select is((select count(*)::int from api.proposals), 1, 'on: the proposals read');
select ok(exists (select 1 from jsonb_array_elements(api.getting_started(null)) x where x ->> 'item' = 'school'),
  'on: getting started offers the Stundenplan');
select is(api.timetable_scan_claim() ->> 'ok', 'true', 'on: a scan may start');
select pg_temp.owner();
select ok(api.ics_feed(pg_temp.token('feed')) ? 'school', 'on: the subscribed feed carries the school');
select pg_temp.act_as_service();
select is(jsonb_array_length(api.shortcut_context(pg_temp.token('sc'), array['school'], null, 3) #> '{school,timetables}'),
  1, 'on: Siri sees the timetable');
select is(jsonb_array_length(api.shortcut_context(pg_temp.token('sc'), array['school'], null, 3) -> 'pack'),
  2, 'on: and the things to bring');

-- ---- a guardian switches it off -------------------------------------------------------------
select pg_temp.act_as_dev('papa');
select lives_ok($$ select api.set_setting(null, 'module.school', 'false') $$, 'a guardian switches the Stundenplan off');
select ok(not app.module_on('school'), 'off: module_on says so');

-- ---- off: the household's devices read no school --------------------------------------------
select is((select count(*)::int from api.schools), 0, 'off: no school');
select is((select count(*)::int from api.school_periods), 0, 'off: no bell times');
select is((select count(*)::int from api.school_terms), 0, 'off: no term');
select is((select count(*)::int from api.subjects), 0, 'off: no subject');
select is((select count(*)::int from api.timetables), 0, 'off: no timetable');
select is((select count(*)::int from api.timetable_lessons), 0, 'off: no lesson');
select is((select count(*)::int from api.timetable_exceptions), 0, 'off: no changed lesson');
select is((select count(*)::int from api.pack_items), 0, 'off: nothing to bring');
select is((select count(*)::int from api.proposals), 0, 'off: no proposal');
select is((select count(*)::int from api.school_holidays), 1, 'off: the holidays stay, they are core');
select ok(not exists (select 1 from jsonb_array_elements(api.getting_started(null)) x where x ->> 'item' = 'school'),
  'off: getting started no longer offers the Stundenplan');

-- ---- off: every kind of write is refused ----------------------------------------------------
select throws_ok($$ select api.school_save(null, '{"name":"Neue Schule"}'::jsonb) $$,
  'P0001', 'WW-MOD-001 module school is switched off', 'off: a new school is refused');
select throws_ok($$ select api.school_save(null, jsonb_build_object('id', pg_temp.id('sch'), 'name', 'Umbenannt')) $$,
  'P0001', 'WW-MOD-001 module school is switched off', 'off: renaming a school is refused');
select throws_ok($$ select api.school_periods_set(null, pg_temp.id('sch'),
  '[{"index":1,"kind":"lesson","starts_at":"08:00","ends_at":"08:45"}]'::jsonb) $$,
  'P0001', 'WW-MOD-001 module school is switched off', 'off: bell times are refused');
select throws_ok($$ select api.school_term_save(null, jsonb_build_object('school_id', pg_temp.id('sch'),
  'name', 'Neu', 'starts_on', current_date, 'ends_on', current_date + 10)) $$,
  'P0001', 'WW-MOD-001 module school is switched off', 'off: a term is refused');
select throws_ok($$ select api.subject_save(null, '{"name":"Latein","short_name":"La","tint":"blue"}'::jsonb) $$,
  'P0001', 'WW-MOD-001 module school is switched off', 'off: a subject is refused');
select throws_ok($$ select api.subject_delete(null, pg_temp.id('unused')) $$,
  'P0001', 'WW-MOD-001 module school is switched off', 'off: deleting a subject is refused');
select throws_ok($$ select api.timetable_save(null, jsonb_build_object('id', pg_temp.id('tt'),
  'profile_id', pg_temp.id('emma'), 'school_id', pg_temp.id('sch'), 'term_id', pg_temp.id('term'),
  'class_label', '3a')) $$,
  'P0001', 'WW-MOD-001 module school is switched off', 'off: a timetable is refused');
select throws_ok($$ select api.timetable_lessons_set(null, pg_temp.id('tt'), '[]'::jsonb) $$,
  'P0001', 'WW-MOD-001 module school is switched off', 'off: the grid is refused');
select throws_ok($$ select api.timetable_exception_save(null, jsonb_build_object(
  'timetable_id', pg_temp.id('tt'), 'on_date', current_date + 3, 'period_index', 1, 'kind', 'cancelled')) $$,
  'P0001', 'WW-MOD-001 module school is switched off', 'off: a changed lesson is refused');
select throws_ok($$ select api.timetable_exception_delete(null, pg_temp.id('ex')) $$,
  'P0001', 'WW-MOD-001 module school is switched off', 'off: removing a changed lesson is refused');
select throws_ok($$ select api.pack_item_save(null, null, pg_temp.id('emma'), current_date + 1, 'Malkasten') $$,
  'P0001', 'WW-MOD-001 module school is switched off', 'off: a thing to bring is refused');
select throws_ok($$ select api.pack_item_delete(null, pg_temp.id('pack')) $$,
  'P0001', 'WW-MOD-001 module school is switched off', 'off: removing a thing to bring is refused');
select throws_ok($$ select api.proposal_resolve(null, pg_temp.id('prop'), 'rejected') $$,
  'P0001', 'WW-MOD-001 module school is switched off', 'off: a proposal cannot be resolved');
select throws_ok($$ select api.timetable_scan_claim() $$,
  'P0001', 'WW-MOD-001 module school is switched off', 'off: no scan starts');
select lives_ok($$ select api.school_holiday_save(null, jsonb_build_object(
  'name', 'Brückentag', 'starts_on', current_date + 40, 'ends_on', current_date + 40, 'kind', 'closure_day')) $$,
  'off: a holiday (core) is still saved');
select is(jsonb_array_length(api.household_export_page(null, 'timetable_lesson') -> 'rows'), 5,
  'off: the export still carries the module''s tables');

-- ---- off: the functions that read as the owner leave the school out -------------------------
select pg_temp.owner();
select ok(not (api.ics_feed(pg_temp.token('feed')) ? 'school'), 'off: the subscribed feed has no school days');
select ok(api.ics_feed(pg_temp.token('feed')) ? 'events', 'off: and still has the calendar');
select pg_temp.act_as_service();
create temp table snap as select api.shortcut_context(pg_temp.token('sc'), array['school'], null, 30) sc,
                                 api.mcp_context(pg_temp.token('mcp'), array['school'], null, 30) mcp;
select is(snap.sc #> '{school,timetables}', '[]'::jsonb, 'off: Siri sees no timetable') from snap;
select is(snap.sc #> '{school,subjects}', '[]'::jsonb, 'off: no subject') from snap;
select is(snap.sc -> 'pack', '[]'::jsonb, 'off: and nothing to bring') from snap;
select is(jsonb_array_length(snap.sc #> '{school,holidays}'), 1, 'off: the holidays stay in the answer') from snap;
select is(snap.mcp #> '{school,lessons}', '[]'::jsonb, 'off: the assistant sees no lesson') from snap;
select throws_ok(format($$ select api.mcp_propose(%L, 'timetable', %L::jsonb) $$, pg_temp.token('mcp'),
                        pg_temp.payload()::text),
  'P0001', 'WW-MOD-001 module school is switched off', 'off: an assistant cannot propose a timetable');

-- ---- off: the data is kept, a job's write is refused, household B is untouched --------------
select pg_temp.owner();
select is((select count(*)::int from app.timetable_lesson where household_id = pg_temp.id('hh_a')), 5,
  'off: the data is kept');
select throws_ok($$ insert into app.pack_item (household_id, profile_id, on_date, title)
                    values (pg_temp.id('hh_a'), pg_temp.id('emma'), current_date, 'Job') $$,
  'P0001', 'WW-MOD-001 module school is switched off', 'off: a job''s write for this household is refused too');
select lives_ok($$ insert into app.pack_item (household_id, profile_id, on_date, title)
                   values (pg_temp.id('hh_b'), pg_temp.id('ben'), current_date, 'Job') $$,
  'off in A: household B is written');
select pg_temp.act_as_dev('bea');
select is((select count(*)::int from api.schools), 1, 'off in A: household B reads its school');
select is((select count(*)::int from api.pack_items), 2, 'off in A: and its things to bring');

-- ---- on again: everything is back -----------------------------------------------------------
select pg_temp.act_as_dev('papa');
select lives_ok($$ select api.set_setting(null, 'module.school', 'true') $$, 'a guardian switches it on again');
select is((select count(*)::int from api.timetable_lessons), 5, 'on again: the lessons are back');
select is((select count(*)::int from api.pack_items), 2, 'on again: the things to bring are back');
select is((select name from api.schools), 'Grundschule am Park', 'on again: the school is unchanged');
select lives_ok($$ select api.pack_item_save(null, null, pg_temp.id('emma'), current_date + 1, 'Malkasten') $$,
  'on again: a thing to bring is noted');
select pg_temp.owner();
select ok(api.ics_feed(pg_temp.token('feed')) ? 'school', 'on again: the feed carries the school');

-- ---- deleting a member and households while the module is off -----------------------------
select pg_temp.act_as_dev('papa');
select api.set_setting(null, 'module.school', 'false');
select pg_temp.owner();
select lives_ok($$ delete from app.profile where id = pg_temp.id('emma') $$,
  'off: a child with a timetable and things to bring can be deleted');
select is((select count(*)::int from app.timetable_lesson where household_id = pg_temp.id('hh_a'))
        + (select count(*)::int from app.pack_item where household_id = pg_temp.id('hh_a')), 0,
  'off: their timetable and things to bring go with them');
select lives_ok($$ delete from app.household where id = pg_temp.id('hh_a') $$,
  'a household with the Stundenplan off can be deleted');
select is((select count(*)::int from app.timetable where household_id = pg_temp.id('hh_a')), 0,
  'and its timetables go with it');
insert into app.household_setting (household_id, key, value) values (pg_temp.id('hh_b'), 'module.school', 'false'::jsonb);
update app.household set deleted_at = now() - interval '400 days' where id = pg_temp.id('hh_b');
select pg_temp.act_as_service();
select lives_ok($$ select api.household_purge_due() $$, 'the purge job removes a household with the Stundenplan off');
select pg_temp.owner();
select is((select count(*)::int from app.school where household_id = pg_temp.id('hh_b')), 0,
  'and its school with it');

select * from finish();
rollback;
