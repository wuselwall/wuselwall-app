begin;
select plan(43);

-- Holidays are core (ADR-024, issue #333), migrations/20261130130000_holidays_core.sql: Ferien
-- are entered, changed, removed and imported by the family's region with the Stundenplan
-- switched off; the household's import brings school holidays for every school, never twice,
-- and only a guardian away from the wall may run it; another household sees none of it.
-- 20261201090000_holiday_import_once.sql: the import for one school does not bring again what
-- the household's import brought for every school, and still brings another school's Ferien.
-- Start from an empty system, whatever the database already holds (all rolled back).
delete from app.household;
delete from app.holiday_feed;
delete from app.holiday_feed_sync;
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

-- ---- household A: Papa (guardian, personal phone), Emma (child) on the iPad, the wall ------------
create temp table sa as
  select api.setup_household('dev-setup', 'A', 'a@example.org', 'longpassword1', 'Papa', '#111111', '123456') r;
grant all on sa to public;
insert into ids select 'hh_a', (r ->> 'household_id')::uuid from sa;
insert into ids select 'papa', (r ->> 'profile_id')::uuid from sa;
insert into app.profile (household_id, display_name, role, kind)
  select pg_temp.id('hh_a'), 'Emma', 'member', 'child';
insert into ids select 'emma', p.id from app.profile p
 where p.household_id = pg_temp.id('hh_a') and p.display_name = 'Emma';
insert into ids select 'usr_ipad', app.create_auth_user('ipad@devices.invalid', 'x1234567890');
insert into ids select 'usr_wall', app.create_auth_user('wall@devices.invalid', 'x1234567890');
insert into app.device (household_id, auth_user_id, label, class, register, profile_id)
  select pg_temp.id('hh_a'), p.auth_user_id, 'A-Phone', 'personal', 'adult', p.id
    from app.profile p where p.id = pg_temp.id('papa');
insert into app.device (household_id, auth_user_id, label, class, register)
  values (pg_temp.id('hh_a'), pg_temp.id('usr_ipad'), 'iPad', 'shared', 'kid'),
         (pg_temp.id('hh_a'), pg_temp.id('usr_wall'), 'Wall', 'kiosk', 'kiosk');
insert into devs
  select 'papa', d.auth_user_id, d.id, d.household_id, 'personal' from app.device d where d.label = 'A-Phone'
  union all
  select 'ipad', d.auth_user_id, d.id, d.household_id, 'shared' from app.device d where d.label = 'iPad'
  union all
  select 'wall', d.auth_user_id, d.id, d.household_id, 'kiosk' from app.device d where d.label = 'Wall';

-- ---- household B: a guardian with a phone ---------------------------------------------------
insert into app.household (name) values ('B');
insert into ids select 'hh_b', id from app.household where name = 'B';
insert into ids select 'usr_b', app.create_auth_user('b@example.org', 'longpassword1');
insert into app.profile (household_id, display_name, role, auth_user_id)
  values (pg_temp.id('hh_b'), 'Bea', 'guardian', pg_temp.id('usr_b'));
insert into app.device (household_id, auth_user_id, label, class, register, profile_id)
  select pg_temp.id('hh_b'), p.auth_user_id, 'B-Phone', 'personal', 'adult', p.id
    from app.profile p where p.auth_user_id = pg_temp.id('usr_b');
insert into devs
  select 'bea', d.auth_user_id, d.id, d.household_id, 'personal' from app.device d where d.label = 'B-Phone';

-- ---- the region's holidays, as the sync would write them (the owner here) --------------------
insert into app.holiday_feed (id, country, kind, starts_on, ends_on, names, nationwide, subdivisions) values
  ('feed-nat', 'CH', 'public', '2026-08-01', '2026-08-01', '{"de":"Bundesfeier","fr":"Fête nationale"}', true, '{}'),
  ('feed-herbst', 'CH', 'school', '2026-10-05', '2026-10-16', '{"de":"Herbstferien","fr":"Vacances d''automne"}', false, '{"CH-ZH"}'),
  ('feed-winter', 'CH', 'school', '2026-12-21', '2027-01-01', '{"de":"Weihnachtsferien"}', false, '{"CH-ZH"}'),
  ('feed-sport', 'CH', 'school', '2027-02-08', '2027-02-19', '{"de":"Sportferien"}', false, '{"CH-ZH"}'),
  ('feed-ag', 'CH', 'school', '2026-10-05', '2026-10-16', '{"de":"Herbstferien AG"}', false, '{"CH-AG"}');

-- ---- a school, then the Stundenplan off --------------------------------------------------------
select pg_temp.act_as_dev('papa');
insert into ids select 'school', (api.school_save(null,
  '{"name":"Schulhaus","region_code":"CH-ZH"}'::jsonb) ->> 'id')::uuid;
-- The Sportferien taken for the school while the Stundenplan was on.
select is(api.holiday_import(null, pg_temp.id('school'), array['feed-sport'], 'de'), 1,
  'on: the Sportferien are imported for the school');
select lives_ok($$ select api.set_setting(null, 'module.school', 'false') $$, 'a guardian switches the Stundenplan off');
select ok(not app.module_on('school'), 'off: module_on says so');
select is((select count(*)::int from api.schools), 0, 'off: the school is hidden');

-- ---- off: Ferien by hand ----------------------------------------------------------------------
insert into ids select 'manual', (api.school_holiday_save(null, jsonb_build_object(
  'name', 'Brückentag', 'starts_on', '2026-10-30', 'ends_on', '2026-10-30', 'kind', 'closure_day')) ->> 'id')::uuid;
select ok(pg_temp.id('manual') is not null, 'off: a free day for the whole family is entered');
select lives_ok($$ select api.school_holiday_save(null, jsonb_build_object(
  'id', pg_temp.id('manual'), 'name', 'Brückentag Freitag', 'starts_on', '2026-10-30', 'ends_on', '2026-10-30',
  'kind', 'closure_day')) $$, 'off: it is changed');
select is((select name from api.school_holidays where id = pg_temp.id('manual')), 'Brückentag Freitag',
  'off: the change reads back');
select lives_ok($$ select api.school_holiday_save(null, jsonb_build_object(
  'id', (select id from api.school_holidays where feed_id = 'feed-sport'), 'school_id', pg_temp.id('school'),
  'name', 'Sportferien', 'starts_on', '2027-02-08', 'ends_on', '2027-02-20', 'kind', 'holiday',
  'source', 'imported')) $$, 'off: the school''s own Ferien are changed, keeping their hidden school');
select is((select school_id from api.school_holidays where feed_id = 'feed-sport'), pg_temp.id('school'),
  'off: they still name the school');

-- ---- off: the household's preview -----------------------------------------------------------
select is(jsonb_array_length(api.household_holiday_import_preview(null, 'CH-ZH', '2026-07-01', '2027-06-30')), 4,
  'the preview lists the region''s public holiday and its three Ferien');
select is((select string_agg(e ->> 'feed_id', ',') from jsonb_array_elements(api.household_holiday_import_preview(null,
  'CH-ZH', '2026-07-01', '2027-06-30')) e), 'feed-nat,feed-herbst,feed-winter,feed-sport',
  'ordered by their first day, without another canton''s');
select is((select (e ->> 'kind') from jsonb_array_elements(api.household_holiday_import_preview(null,
  'CH-ZH', '2026-07-01', '2027-06-30')) e where e ->> 'feed_id' = 'feed-herbst'), 'holiday',
  'Ferien come as holiday');
select is((select (e ->> 'already_imported')::boolean from jsonb_array_elements(api.household_holiday_import_preview(null,
  'CH-ZH', '2026-07-01', '2027-06-30')) e where e ->> 'feed_id' = 'feed-sport'), true,
  'Ferien the school already has count as imported');
select is((select (e ->> 'already_imported')::boolean from jsonb_array_elements(api.household_holiday_import_preview(null,
  'CH-ZH', '2026-07-01', '2027-06-30')) e where e ->> 'feed_id' = 'feed-herbst'), false,
  'the others do not');
-- A manual day inside the Weihnachtsferien.
select api.school_holiday_save(null, jsonb_build_object(
  'name', 'Silvester', 'starts_on', '2026-12-31', 'ends_on', '2026-12-31', 'kind', 'closure_day'));
select is((select (e ->> 'overlaps_existing')::boolean from jsonb_array_elements(api.household_holiday_import_preview(null,
  'CH-ZH', '2026-07-01', '2027-06-30')) e where e ->> 'feed_id' = 'feed-winter'), true,
  'Ferien that overlap a manual day are flagged');
select is((select (e ->> 'overlaps_existing')::boolean from jsonb_array_elements(api.household_holiday_import_preview(null,
  'CH-ZH', '2026-07-01', '2027-06-30')) e where e ->> 'feed_id' = 'feed-herbst'), false,
  'Ferien without one are not');
select throws_ok($$ select api.household_holiday_import_preview(null, 'Zürich', '2026-07-01', '2027-06-30') $$,
  '22023', 'WW-SCH-001 school invalid', 'the preview needs a region code');
select throws_ok($$ select api.household_holiday_import_preview(null, 'CH-ZH', '2024-01-01', '2027-06-30') $$,
  '22023', 'WW-SCH-001 school invalid', 'a window over 800 days is refused');

-- ---- who may import -----------------------------------------------------------------------------
reset role;
select pg_temp.act_as_dev('ipad');
select throws_ok($$ select api.household_holiday_import(pg_temp.id('emma'), array['feed-herbst'], 'de') $$,
  '42501', 'guardian required', 'a child cannot import');
reset role;
select pg_temp.act_as_dev('wall');
select throws_ok($$ select api.household_holiday_import(pg_temp.id('papa'), array['feed-herbst'], 'de') $$,
  '42501', 'not allowed on a kiosk', 'nobody imports on the wall');
reset role;
set local role anon;
select throws_ok($$ select api.household_holiday_import(null, array['feed-herbst'], 'de') $$,
  '42501', 'permission denied for function household_holiday_import', 'anonymous callers cannot import');
select throws_ok($$ select api.household_holiday_import_preview(null, 'CH-ZH', '2026-07-01', '2027-06-30') $$,
  '42501', 'permission denied for function household_holiday_import_preview', 'nor preview');

-- ---- off: the household's import --------------------------------------------------------------
reset role;
select pg_temp.act_as_dev('papa');
select is(api.household_holiday_import(null, array['feed-herbst', 'feed-winter', 'feed-sport', 'feed-unknown'], 'fr'), 2,
  'the import brings the two new Ferien, skips the school''s and the unknown id');
select is((select school_id from api.school_holidays where feed_id = 'feed-herbst'), null::uuid,
  'they are for every school of the family');
select is((select kind || ' ' || source from api.school_holidays where feed_id = 'feed-herbst'), 'holiday imported',
  'as imported Ferien');
select is((select name from api.school_holidays where feed_id = 'feed-herbst'), 'Vacances d''automne',
  'named in the language asked for');
select is((select name from api.school_holidays where feed_id = 'feed-winter'), 'Weihnachtsferien',
  'or in German where the feed has no other');
select is(api.household_holiday_import(null, array['feed-herbst', 'feed-winter'], 'de'), 0,
  'importing them again brings nothing');
select is((select count(*)::int from api.school_holidays where feed_id = 'feed-sport'), 1,
  'the school''s Sportferien are there once');
select is((select count(*)::int from jsonb_array_elements(api.household_holiday_import_preview(null,
  'CH-ZH', '2026-07-01', '2027-06-30')) e where (e ->> 'already_imported')::boolean), 3,
  'the preview now flags the three Ferien');
reset role;
select ok(exists (select 1 from app.audit_log where entity_type = 'school_holiday' and action = 'create'
  and household_id = pg_temp.id('hh_a') and diff ->> 'feed_id' = 'feed-herbst'), 'the import is audited');

-- ---- off: deleting ------------------------------------------------------------------------------
select pg_temp.act_as_dev('papa');
select lives_ok($$ select api.school_holiday_delete(null, (select id from api.school_holidays where feed_id = 'feed-winter')) $$,
  'off: imported Ferien are deleted');

-- ---- on again: the import for one school after the household's ------------------------------
-- feed-herbst is the family's (every school), feed-sport the first school's.
select lives_ok($$ select api.set_setting(null, 'module.school', 'true') $$, 'the Stundenplan is on again');
insert into ids select 'school2', (api.school_save(null,
  '{"name":"Oberstufe","region_code":"CH-ZH"}'::jsonb) ->> 'id')::uuid;
select is((select (e ->> 'already_imported')::boolean from jsonb_array_elements(api.holiday_import_preview(null,
  pg_temp.id('school2'), 'CH-ZH', '2026-07-01', '2027-06-30')) e where e ->> 'feed_id' = 'feed-herbst'), true,
  'the preview for a school counts the family''s Ferien as imported');
select is((select (e ->> 'already_imported')::boolean from jsonb_array_elements(api.holiday_import_preview(null,
  pg_temp.id('school2'), 'CH-ZH', '2026-07-01', '2027-06-30')) e where e ->> 'feed_id' = 'feed-sport'), false,
  'but not the Ferien of another school');
select is(api.holiday_import(null, pg_temp.id('school2'), array['feed-herbst', 'feed-sport'], 'de'), 1,
  'the import for a school skips the family''s Ferien and brings the other school''s');
select is((select count(*)::int from api.school_holidays where feed_id = 'feed-herbst'), 1, 'the family''s Herbstferien are there once');
select is((select count(*)::int from api.school_holidays where feed_id = 'feed-sport'
  and school_id = pg_temp.id('school2')), 1,
  'the Sportferien are imported for the second school');
select is((select count(*)::int from api.school_holidays where feed_id = 'feed-sport'), 2, 'beside the first school''s');
select is(api.holiday_import(null, pg_temp.id('school'), array['feed-herbst'], 'de'), 0,
  'the first school does not get the family''s Ferien again either');

-- ---- household B sees none of it --------------------------------------------------------------
reset role;
select pg_temp.act_as_dev('bea');
select is((select count(*)::int from api.school_holidays), 0, 'another household reads none of A''s holidays');
select is((select count(*)::int from jsonb_array_elements(api.household_holiday_import_preview(null,
  'CH-ZH', '2026-07-01', '2027-06-30')) e where (e ->> 'already_imported')::boolean), 0,
  'and its preview counts none of them as its own');

-- ---- announced ------------------------------------------------------------------------------------
reset role;
select ok(api.server_info() -> 'features' ?& array['household-holidays', 'holidays', 'modules'],
  'the server announces household-holidays beside what it announced before');

select * from finish();
rollback;
