begin;
select plan(73);

-- Einkaufen behind its switch (ADR-024, issue #345), migrations/20261130111000_module_shopping.sql:
-- the guarded tables, the intake contract the meal plan uses, what a household with the module
-- off reads and may write, the other household, the module on again, and deleting a member and
-- the household while it is off.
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
create temp table kept (name text primary key, r jsonb);
grant all on kept to public;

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
-- The owner inside a device's request, as a security definer function of api runs.
create function pg_temp.definer() returns void language plpgsql as $$
begin
  perform set_config('role', 'postgres', true);
end $$;
-- The owner without a request: a job, a migration.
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

create function pg_temp.add_dev(p_name text, p_user text, p_hh text, p_profile text, p_class text,
  p_register text) returns void language plpgsql as $$
declare
  v_id  uuid := gen_random_uuid();
  v_usr uuid := (select usr from users where name = p_user);
  v_hh  uuid := pg_temp.id(p_hh);
begin
  insert into app.device (id, household_id, auth_user_id, label, class, register, profile_id)
  values (v_id, v_hh, v_usr, p_name, p_class, p_register, pg_temp.id(p_profile));
  insert into devs values (p_name, v_usr, v_id, v_hh, p_class);
end $$;

-- Every shopping read a device makes, in one number.
create function pg_temp.shopping_rows() returns int language sql as $$
  select (select count(*)::int from api.shopping_items) + (select count(*)::int from api.shopping_lists)
       + (select count(*)::int from api.shopping_categories) + (select count(*)::int from api.shopping_catalog)
       + (select count(*)::int from api.shopping_trips) + (select count(*)::int from api.shopping_trip_items)
       + (select count(*)::int from api.match_corrections) + (select count(*)::int from api.shopping_item_meals)
$$;
create function pg_temp.trip_notices(p_actor uuid) returns int language sql as $$
  select count(*)::int from jsonb_array_elements(api.notices(p_actor)) x where x ->> 'kind' = 'shopping'
$$;

-- ---- household A: Papa and Mama (guardians, phones); B: Bea ------------------------------------
create temp table sa as
  select api.setup_household('dev-setup', 'A', 'a@example.org', 'longpassword1', 'Papa', '#111111', '123456') r;
grant all on sa to public;
insert into ids select 'hh_a', (r ->> 'household_id')::uuid from sa;
insert into ids select 'papa', (r ->> 'profile_id')::uuid from sa;
insert into users select 'papa', auth_user_id from app.profile where id = pg_temp.id('papa');
insert into users select n, app.create_auth_user(n || '@example.org', 'longpassword1')
  from unnest(array['bea', 'mama']) n;

insert into app.household (name) values ('B');
insert into ids select 'hh_b', id from app.household where name = 'B';
with ins as (insert into app.profile (household_id, display_name, role, auth_user_id)
  select pg_temp.id('hh_b'), 'Bea', 'guardian', usr from users where name = 'bea' returning id)
insert into ids select 'bea', id from ins;
with ins as (insert into app.profile (household_id, display_name, role, auth_user_id)
  select pg_temp.id('hh_a'), 'Mama', 'guardian', usr from users where name = 'mama' returning id)
insert into ids select 'mama', id from ins;

select pg_temp.add_dev('papa', 'papa', 'hh_a', 'papa', 'personal', 'adult');
select pg_temp.add_dev('mama', 'mama', 'hh_a', 'mama', 'personal', 'adult');
select pg_temp.add_dev('bea', 'bea', 'hh_b', 'bea', 'personal', 'adult');

-- ---- 1. what is guarded ---------------------------------------------------------------------
select is((select array_agg(table_name order by table_name) from app.module_table where module = 'shopping'),
  array['catalog_item', 'match_correction', 'shopping_category', 'shopping_item', 'shopping_item_alias',
        'shopping_list', 'shopping_op', 'shopping_run', 'shopping_trip']::text[],
  'the nine tables of Einkaufen are under its switch');
select ok(not exists (select 1 from app.module_table
                       where module = 'shopping' and table_name in ('match_word', 'recipe_ingredient', 'meal_plan_entry')),
  'the dictionary and the meal plan''s tables are not');
select ok(not exists (
    select 1 from pg_catalog.pg_proc p join pg_catalog.pg_namespace n on n.oid = p.pronamespace
     where (n.nspname, p.proname) in (('app', 'meal_shopping_rows'), ('api', 'meal_shopping_preview'),
                                      ('api', 'meal_shopping_generate'))
       and pg_catalog.pg_get_functiondef(p.oid)
           ~ 'app\.(shopping_(list|item|trip|category|op|item_alias|run)|catalog_item|match_correction)\M'),
  'the meal plan''s seam reads and writes no shopping table: it goes through the intake');

-- ---- 2. on: everything as before --------------------------------------------------------------
select pg_temp.act_as_dev('papa');
insert into ids select 'milch', api.shopping_add_item(null, 'Milch');
insert into ids select 'brot', api.shopping_add_item(null, 'Brot');
select lives_ok($$ select api.shopping_toggle_item(null, pg_temp.id('brot')) $$, 'on: an item is ticked');
select lives_ok($$ select api.shopping_finish(null) $$, 'on: a trip is finished');
insert into ids select 'list_a', id from api.shopping_lists where is_default;
insert into ids select 'cat_a', id from api.shopping_categories where list_id = pg_temp.id('list_a') and key = 'dairy';
select lives_ok($$ select api.shopping_set_category(null, pg_temp.id('milch'), pg_temp.id('cat_a')) $$,
  'on: a category is chosen, and the word learned');
select lives_ok($$ select api.shopping_start(null) $$, 'on: Papa goes shopping');
select pg_temp.act_as_dev('mama');
select is(pg_temp.trip_notices(pg_temp.id('mama')), 1, 'on: Mama is told');
select lives_ok($$ select api.shopping_add_item(null, 'Butter') $$, 'on: and adds something');
select pg_temp.act_as_dev('papa');
select cmp_ok(pg_temp.shopping_rows(), '>=', 7, 'on: items, lists, categories, catalogue, trips and words read');

-- The meal plan's seam through the intake: a recipe, two meals, preview and generate.
insert into ids select 'nudeln', (api.recipe_save(null, jsonb_build_object(
  'title', 'Nudeln', 'servings_default', 2,
  'ingredients', jsonb_build_array(
    jsonb_build_object('raw_name', 'Spaghetti', 'quantity', '200', 'unit', 'g'),
    jsonb_build_object('raw_name', 'Milch', 'quantity', '0.2', 'unit', 'l')))) ->> 'id')::uuid;
select lives_ok($$ select api.meal_set(null, jsonb_build_object('on_date', '2026-12-01', 'slot', 'dinner',
  'recipe_id', pg_temp.id('nudeln'))) $$, 'on: a meal is planned');
select lives_ok($$ select api.meal_set(null, jsonb_build_object('on_date', '2026-12-02', 'slot', 'dinner',
  'recipe_id', pg_temp.id('nudeln'))) $$, 'on: and another');
insert into kept select 'preview', api.meal_shopping_preview(null, '2026-12-01', '2026-12-02');
select is((select jsonb_agg(x ->> 'name' || ':' || (x ->> 'already_on_list') order by x ->> 'name')
             from kept, jsonb_array_elements(r) x where name = 'preview'),
  '["Milch:true", "Spaghetti:false"]'::jsonb, 'the preview asks the intake what is on the list already');
insert into kept select 'generate', api.meal_shopping_generate(null, '2026-12-01', '2026-12-02',
  (select array_agg(x ->> 'key') from kept, jsonb_array_elements(r) x where name = 'preview'));
select is((select r from kept where name = 'generate'), '{"added": 2}'::jsonb, 'generate answers as before');
select is((select quantity || ' ' || count from api.shopping_items where name = 'Spaghetti'), '400 g 1',
  'a new line is added with its quantity');
select is((select count from api.shopping_items where name = 'Milch'), 2,
  'a line already on the list merges into it, as before');
reset role;
select is((select source -> 0 ->> 'module' from app.shopping_item where name = 'Spaghetti'), 'meals',
  'the item names the module it came from');
select is((select jsonb_array_length(source -> 0 -> 'ref') || '/' || cardinality(source_meal_entry_ids)
             from app.shopping_item where name = 'Spaghetti'), '2/2',
  'and its meals, in the new column and in the old one the previous app reads');
select is((select jsonb_array_length(source -> 0 -> 'ref') from app.shopping_item where id = pg_temp.id('milch')), 2,
  'a merged item gains the meals too');

insert into ids select 'tile', catalog_item_id from app.shopping_item where id = pg_temp.id('brot');
insert into ids select 'word', id from app.match_correction where household_id = pg_temp.id('hh_a');

-- The intake for any module: added, merged and already, per item.
select pg_temp.act_as_dev('papa');
select pg_temp.definer();
insert into kept select 'intake', app.shopping_intake(pg_temp.id('hh_a'), pg_temp.id('papa'),
  '[{"key": "a", "name": "Bananen", "ref": "t1"},
    {"key": "b", "name": "Spaghetti", "quantity": "1 Pack"},
    {"key": "c", "name": "Milch", "once": true}]'::jsonb,
  '{"module": "trips", "ref": "trip-1"}'::jsonb);
select is((select jsonb_agg(x ->> 'key' || ':' || (x ->> 'status')) from kept, jsonb_array_elements(r -> 'items') x
            where name = 'intake'),
  '["a:added", "b:merged", "c:already"]'::jsonb, 'the intake answers per item: added, merged, already there');
select is((select r ->> 'list_id' from kept where name = 'intake'), pg_temp.id('list_a')::text,
  'shopping chooses the list: the default one');
select is((select count || '|' || quantity from app.shopping_item where name = 'Milch' and trip_id is null), '2|0.4 l',
  'an item asked for once is left as it is');
select is((select jsonb_agg(e ->> 'module' order by e ->> 'module') from app.shopping_item, jsonb_array_elements(source) e
            where name = 'Spaghetti'), '["meals", "trips"]'::jsonb, 'an item keeps every module it came from');
select ok((select source_meal_entry_ids is null and source = '[{"module": "trips", "ref": ["t1"]}]'::jsonb
             from app.shopping_item where name = 'Bananen'),
  'another module''s item names its own reference, not the meals');
select is((select category_id from app.shopping_item where name = 'Bananen') is not null, true,
  'the category comes from the name');
select is((select jsonb_agg(x ->> 'name' || ':' || (x ->> 'on_list'))
             from jsonb_array_elements(app.shopping_intake_preview(pg_temp.id('hh_a'),
               jsonb_build_array(jsonb_build_object('key', 1, 'name', 'x', 'catalog_item_id',
                                   (select catalog_item_id from app.shopping_item where id = pg_temp.id('brot'))),
                                 jsonb_build_object('key', 2, 'name', 'Zimt')))) x),
  '["Brot:false", "Zimt:false"]'::jsonb, 'the preview names a catalogue entry by its name');
select is(pg_temp.error_hint($$ select app.shopping_intake(pg_temp.id('hh_a'), pg_temp.id('papa'), '[]', '{}') $$),
  'intake_invalid', 'the intake wants to know which module asks');
select is(pg_temp.error_hint($$ select app.shopping_intake(pg_temp.id('hh_b'), pg_temp.id('papa'), '[]', '{"module": "x"}') $$),
  'actor_invalid', 'and puts nothing on another household''s list');
select is((select app.shopping_intake(pg_temp.id('hh_a'), pg_temp.id('papa'), '[{"name": "Zimt"}]', '{"module": "rituals"}')
             -> 'items' -> 0 ->> 'status'), 'added', 'a source without a reference is fine');
select is((select source from app.shopping_item where name = 'Zimt'), '[{"module": "rituals", "ref": []}]'::jsonb,
  'and the item names the module alone');
select pg_temp.act_as_dev('papa');
select throws_ok($$ select app.shopping_intake(pg_temp.id('hh_a'), pg_temp.id('papa'), '[]', '{"module": "x"}') $$,
  '42501', null, 'a device cannot call the intake itself');

-- ---- 3. a guardian switches Einkaufen off --------------------------------------------------------
-- (Oma, who has no account, added the butter.)
select pg_temp.owner();
with ins as (insert into app.profile (household_id, display_name, role)
  select pg_temp.id('hh_a'), 'Oma', 'member' returning id)
insert into ids select 'oma', id from ins;
update app.shopping_item set added_by = pg_temp.id('oma') where name = 'Butter';
select pg_temp.act_as_dev('papa');
select lives_ok($$ select api.set_setting(null, 'module.shopping', 'false') $$, 'a guardian switches Einkaufen off');
select is(pg_temp.shopping_rows(), 0, 'off: the household''s devices read no shopping row');
select pg_temp.act_as_dev('mama');
select is(pg_temp.shopping_rows(), 0, 'off: on every device');
select is(pg_temp.trip_notices(pg_temp.id('mama')), 0, 'off: nobody is told of a trip');

select pg_temp.act_as_dev('papa');
select is(pg_temp.error_hint($$ select api.shopping_add_item(null, 'Eier') $$), 'module_off', 'off: adding is refused');
select is(pg_temp.error_hint($$ select api.shopping_toggle_item(null, pg_temp.id('milch')) $$), 'module_off',
  'off: ticking is refused');
select is(pg_temp.error_hint($$ select api.shopping_adjust_count(null, pg_temp.id('milch'), 1) $$), 'module_off',
  'off: counting is refused');
select is(pg_temp.error_hint($$ select api.shopping_finish(null) $$), 'module_off', 'off: finishing a trip is refused');
select throws_ok($$ select api.shopping_apply(null, jsonb_build_array(jsonb_build_object(
    'op_id', gen_random_uuid(), 'kind', 'add', 'item_id', gen_random_uuid(), 'name', 'Eier'))) $$,
  'P0001', 'WW-MOD-001 module shopping is switched off', 'off: the outbox''s batch is refused as a whole');
select is(pg_temp.error_hint($$ select api.shopping_apply(null, '[]') $$), 'module_off',
  'off: an empty batch answers no items either');
select is(pg_temp.error_hint($$ select api.shopping_list_create(null, 'Drogerie') $$), 'module_off',
  'off: a list is not created');
select is(pg_temp.error_hint($$ select api.shopping_list_set_default(null, pg_temp.id('list_a')) $$), 'module_off',
  'off: the default list stays');
select is(pg_temp.error_hint($$ select api.shopping_category_save(null, pg_temp.id('list_a'), null, 'Bio') $$),
  'module_off', 'off: a category is not added');
select is(pg_temp.error_hint($$ select api.catalog_item_update(null, pg_temp.id('tile'), 'Vollmilch') $$),
  'module_off', 'off: a tile is not renamed');
select is(pg_temp.error_hint($$ select api.match_correction_forget(null, pg_temp.id('word')) $$), 'module_off',
  'off: a learned word is not forgotten');
select is(pg_temp.error_hint($$ select api.shopping_start(null) $$), 'module_off', 'off: a trip is not started');
select is(pg_temp.error_hint($$ select api.shopping_leave(null) $$), 'module_off',
  'off: the trip in progress is not changed either');
select is(pg_temp.error_hint($$ select api.meal_shopping_preview(null, '2026-12-01', '2026-12-31') $$), 'module_off',
  'off: the meal plan''s preview says that Einkaufen is off');
select throws_ok($$ select api.meal_shopping_generate(null, '2026-12-01', '2026-12-31', array['x']) $$,
  'P0001', 'WW-MOD-001 module shopping is switched off', 'off: and generating says so too');
select lives_ok($$ select api.meal_set(null, jsonb_build_object('on_date', '2026-12-03', 'slot', 'dinner',
  'recipe_id', pg_temp.id('nudeln'))) $$, 'off: the meal plan itself works');
select pg_temp.definer();
select is(pg_temp.error_hint($$ select app.shopping_intake(pg_temp.id('hh_a'), pg_temp.id('papa'),
  '[{"name": "Eier"}]', '{"module": "trips"}') $$), 'module_off', 'off: the intake refuses');
select is(pg_temp.error_hint($$ select app.shopping_intake_preview(pg_temp.id('hh_a'), '[]') $$), 'module_off',
  'off: and so does its preview');

-- The export still holds it.
select pg_temp.act_as_dev('papa');
select lives_ok($$ select api.household_export_begin(null) $$, 'off: a guardian starts the export');
select cmp_ok(jsonb_array_length(api.household_export_page(null, 'shopping_item', null, 100) -> 'rows'), '>=', 4,
  'off: the export still contains the shopping list');

select pg_temp.owner();
select cmp_ok((select count(*)::int from app.shopping_item where household_id = pg_temp.id('hh_a')), '>=', 4,
  'off: every item is kept');
select is(pg_temp.error_hint(format($$ insert into app.shopping_list (household_id, name) values (%L, 'Job') $$,
    pg_temp.id('hh_a'))), 'module_off', 'off: a write without a request (a job) is refused for this household');
insert into app.household (name) values ('C');
insert into ids select 'hh_c', id from app.household where name = 'C';
insert into app.household_setting (household_id, key, value) values (pg_temp.id('hh_c'), 'module.shopping', 'false');
select lives_ok($$ select app.shopping_ensure_lists(pg_temp.id('hh_c')) $$,
  'a family without Einkaufen is set up without a first list');
select is((select count(*)::int from app.shopping_list where household_id = pg_temp.id('hh_c')), 0, 'and has none');

-- The other household is untouched.
select pg_temp.act_as_dev('bea');
select lives_ok($$ select api.shopping_add_item(null, 'Kaffee') $$, 'off in A: B still adds');
select is((select string_agg(name, ',') from api.shopping_items), 'Kaffee', 'and reads its own list');

-- A member leaves the family while off (deactivated: profiles are never deleted, so the items
-- they added keep their name).
select pg_temp.act_as_dev('papa');
select lives_ok($$ select api.member_deactivate(null, pg_temp.id('oma')) $$, 'off: a member can be removed');
reset role;
select is((select added_by from app.shopping_item where name = 'Butter'), pg_temp.id('oma'),
  'and the item they added still names them');
-- A profile deleted outright (no function does so today) only loses its name on the items.
select pg_temp.owner();
select lives_ok($$ delete from app.profile where id = pg_temp.id('oma') $$,
  'off: a deleted profile''s name is cleared from the items it added');
select is((select added_by from app.shopping_item where name = 'Butter'), null, 'and the item stays');

-- ---- 4. on again --------------------------------------------------------------------------------
select pg_temp.act_as_dev('papa');
select lives_ok($$ select api.set_setting(null, 'module.shopping', 'true') $$, 'a guardian switches Einkaufen on again');
select is((select string_agg(name, ',' order by name) from api.shopping_items),
  'Bananen,Butter,Milch,Spaghetti,Zimt', 'on again: the list is back as it was');
select cmp_ok(pg_temp.shopping_rows(), '>=', 7, 'on again: and everything else');
select lives_ok($$ select api.shopping_add_item(null, 'Eier') $$, 'on again: adding works');

-- ---- 5. deleting the household while it is off ---------------------------------------------------
select lives_ok($$ select api.set_setting(null, 'module.shopping', 'false') $$, 'off once more');
select pg_temp.owner();
select lives_ok($$ delete from app.household where id = pg_temp.id('hh_a') $$,
  'a household with Einkaufen off can be deleted, its shopping rows with it');
select is((select count(*)::int from app.shopping_item where household_id = pg_temp.id('hh_a')), 0, 'nothing of it is left');
select is((select count(*)::int from app.shopping_item where household_id = pg_temp.id('hh_b')), 1, 'B keeps its list');

select * from finish();
rollback;
