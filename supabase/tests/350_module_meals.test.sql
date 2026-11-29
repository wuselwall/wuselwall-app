begin;
select plan(48);

-- The meal plan behind its switch (ADR-024, migrations/20261130112000_module_meals.sql): on,
-- nothing changes; switched off by a guardian, the household's devices read no recipe and no
-- meal and every write is refused, the assistant's context and the week review leave the meal
-- plan out, and the other household is untouched; on again, everything is back. Deleting a
-- member or the household still works while it is off. Start from an empty system, whatever
-- the database already holds (all rolled back).
delete from app.household;
delete from app.setup_token;
insert into app.setup_token (token_hash) values (encode(extensions.digest('dev-setup', 'sha256'), 'hex'));

create temp table ids (name text primary key, id uuid);
grant all on ids to public;
create temp table devs (name text primary key, usr uuid, dev uuid, hh uuid);
grant all on devs to public;

create function pg_temp.act_as_dev(p_name text) returns void language plpgsql as $$
declare d devs;
begin
  select * into d from devs where name = p_name;
  perform set_config('request.jwt.claims', jsonb_build_object('sub', d.usr, 'role', 'authenticated',
    'household_id', d.hh, 'device_id', d.dev, 'device_class', 'personal')::text, true);
  perform set_config('role', 'authenticated', true);
end $$;
create function pg_temp.owner() returns void language plpgsql as $$
begin
  perform set_config('role', 'postgres', true);
  perform set_config('request.jwt.claims', '', true);
end $$;
create function pg_temp.id(p_name text) returns uuid language sql as $$
  select id from ids where name = p_name
$$;
-- Days from tomorrow on, so the assistant's window (a week back, 400 days ahead) always fits.
create function pg_temp.d(p_offset int) returns date language sql as $$
  select current_date + 1 + p_offset
$$;
create function pg_temp.monday() returns date language sql as $$
  select pg_temp.d(0) - (extract(isodow from pg_temp.d(0))::int - 1)
$$;
-- What the assistant's keys read (app.key_context), for Papa.
create function pg_temp.key_context(p_parts text[]) returns jsonb language plpgsql as $$
declare a app.actor_t;
begin
  a.household_id := pg_temp.id('hh_a');
  a.profile_id := pg_temp.id('papa');
  a.profile_role := 'guardian';
  a.device_id := (select dev from devs where name = 'papa');
  a.device_class := 'personal';
  a.origin := 'app';
  return app.key_context(a, p_parts, pg_temp.d(0), 1);
end $$;

-- ---- household A: Papa (guardian, phone) and Emma (child) ------------------------------------
create temp table sa as
  select api.setup_household('dev-setup', 'A', 'a@example.org', 'longpassword1', 'Papa', '#111111', '123456') r;
grant all on sa to public;
insert into ids select 'hh_a', (r ->> 'household_id')::uuid from sa;
insert into ids select 'papa', (r ->> 'profile_id')::uuid from sa;
insert into app.profile (household_id, display_name, role, kind)
  values (pg_temp.id('hh_a'), 'Emma', 'member', 'child');
insert into ids select 'emma', id from app.profile where display_name = 'Emma';
insert into app.device (household_id, auth_user_id, label, class, register, profile_id)
  select pg_temp.id('hh_a'), p.auth_user_id, 'A-Phone', 'personal', 'adult', p.id
    from app.profile p where p.id = pg_temp.id('papa');
insert into devs select 'papa', d.auth_user_id, d.id, d.household_id from app.device d where d.label = 'A-Phone';
-- A tile of A's list that a recipe will name.
select app.shopping_ensure_lists(pg_temp.id('hh_a'));
insert into app.catalog_item (household_id, list_id, name, folded_name)
  select pg_temp.id('hh_a'), l.id, 'Hackfleisch', app.fold('Hackfleisch')
    from app.shopping_list l where l.household_id = pg_temp.id('hh_a') and l.is_default;
insert into ids select 'tile', id from app.catalog_item where name = 'Hackfleisch';

-- ---- household B, made by hand ----------------------------------------------------------------
insert into app.household (name) values ('B');
insert into ids select 'hh_b', id from app.household where name = 'B';
insert into ids select 'b_user', app.create_auth_user('b@example.org', 'longpassword1');
insert into app.profile (household_id, display_name, role, auth_user_id)
  values (pg_temp.id('hh_b'), 'B', 'guardian', pg_temp.id('b_user'));
insert into app.device (household_id, auth_user_id, label, class, register, profile_id)
  select pg_temp.id('hh_b'), p.auth_user_id, 'B-Phone', 'personal', 'adult', p.id
    from app.profile p where p.auth_user_id = pg_temp.id('b_user');
insert into devs select 'b', d.auth_user_id, d.id, d.household_id from app.device d where d.label = 'B-Phone';

-- ---- the table guards ---------------------------------------------------------------------------
select pg_temp.owner();
select set_eq($$ select table_name from app.module_table where module = 'meals' $$,
  array['recipe', 'recipe_ingredient', 'meal_plan_entry'], 'the meal plan guards its three tables');
select ok(not exists (select 1 from app.module_table where table_name in ('meal_wish', 'tradition_meal', 'shopping_item')
                                                       and module = 'meals'),
  'wishes, traditions and the shopping list are not the meal plan''s');

-- ---- on: nothing changes ------------------------------------------------------------------------
select pg_temp.act_as_dev('papa');
insert into ids select 'lasagne', (api.recipe_save(null, jsonb_build_object(
  'title', 'Lasagne', 'servings_default', 4,
  'ingredients', jsonb_build_array(
    jsonb_build_object('raw_name', 'Hackfleisch', 'quantity', '500', 'unit', 'g',
                       'catalog_item_id', pg_temp.id('tile')),
    jsonb_build_object('raw_name', 'Salz')))) ->> 'id')::uuid;
select lives_ok($$ select api.meal_set(null, jsonb_build_object('on_date', pg_temp.d(0), 'slot', 'dinner',
  'recipe_id', pg_temp.id('lasagne'), 'cook_profile_id', pg_temp.id('emma'))) $$, 'on: a meal is planned');
select lives_ok($$ select api.meal_set(null, jsonb_build_object('on_date', pg_temp.d(0), 'slot', 'lunch', 'free_text', 'Suppe')) $$,
  'on: a second one');
-- A meal of last month, for the history.
select lives_ok($$ select api.meal_set(null, jsonb_build_object('on_date', current_date - 30, 'slot', 'dinner', 'free_text', 'Fondue')) $$,
  'on: a meal of last month');
select is((select count(*)::int from api.recipes), 1, 'on: the recipe reads');
select is((select count(*)::int from api.recipe_ingredients), 2, 'on: its ingredients read');
select is((select count(*)::int from api.meal_plan_entries), 3, 'on: the meals read');
select is((select count(*)::int from api.meal_history), 1, 'on: the history reads');
select is(jsonb_array_length(api.week_review(pg_temp.monday()) -> 'meals'), 2, 'on: the week review lists the meals');
select is((select m -> 'highlight' ->> 'kind' from jsonb_array_elements(api.week_review(pg_temp.monday()) -> 'members') m
            where (m ->> 'profile_id')::uuid = pg_temp.id('emma')), 'cooked', 'on: Emma''s highlight is the meal she cooked');
select pg_temp.owner();
select is(jsonb_array_length(pg_temp.key_context(array['meals']) -> 'meals'), 2,
  'on: the assistant reads the day''s meals');
select is(jsonb_array_length(pg_temp.key_context(array['recipes']) -> 'recipes'), 1,
  'on: the assistant reads the recipes');

-- ---- switched off by a guardian -----------------------------------------------------------------
select pg_temp.act_as_dev('papa');
select lives_ok($$ select api.set_setting(null, 'module.meals', 'false') $$, 'a guardian switches Essen off');
select ok(app.module_on('shopping'), 'off: the shopping list stays on');

select is((select count(*)::int from api.recipes), 0, 'off: no recipe reads');
select is((select count(*)::int from api.recipe_ingredients), 0, 'off: no ingredient reads');
select is((select count(*)::int from api.meal_plan_entries), 0, 'off: no meal reads');
select is((select count(*)::int from api.meal_history), 0, 'off: the history reads empty');

select throws_ok($$ select api.recipe_save(null, '{"title":"Kekse"}'::jsonb) $$, 'P0001',
  'WW-MOD-001 module meals is switched off', 'off: a new recipe is refused');
select throws_ok($$ select api.recipe_save(null, jsonb_build_object('id', pg_temp.id('lasagne'), 'title', 'Lasagne 2')) $$,
  'P0001', 'WW-MOD-001 module meals is switched off', 'off: changing a recipe is refused');
select throws_ok($$ select api.recipe_delete(null, pg_temp.id('lasagne')) $$, 'P0001',
  'WW-MOD-001 module meals is switched off', 'off: deleting a recipe is refused');
select throws_ok($$ select api.meal_set(null, jsonb_build_object('on_date', pg_temp.d(1), 'slot', 'dinner', 'free_text', 'Pizza')) $$,
  'P0001', 'WW-MOD-001 module meals is switched off', 'off: planning a meal is refused');
select throws_ok($$ select api.meal_move(null, pg_temp.d(0), 'dinner', pg_temp.d(2), 'dinner') $$, 'P0001',
  'WW-MOD-001 module meals is switched off', 'off: moving a meal is refused');
select throws_ok($$ select api.meal_eating_set(null, pg_temp.d(0), 'dinner', pg_temp.id('emma'), false) $$, 'P0001',
  'WW-MOD-001 module meals is switched off', 'off: an eating correction is refused');
select throws_ok($$ select api.meal_clear(null, pg_temp.d(0), 'lunch') $$, 'P0001',
  'WW-MOD-001 module meals is switched off', 'off: clearing a meal is refused');

-- What composes the meal plan into its own answer leaves it out, in the same shape.
select is(api.week_review(pg_temp.monday()) -> 'meals', '[]'::jsonb, 'off: the week review has no meals');
select ok(not exists (select 1 from jsonb_array_elements(api.week_review(pg_temp.monday()) -> 'members') m
                       where m -> 'highlight' ->> 'kind' = 'cooked'),
  'off: nobody''s highlight is a meal they cooked');
select pg_temp.owner();
select is(pg_temp.key_context(array['meals']) -> 'meals', '[]'::jsonb, 'off: the assistant reads no meal');
select is(pg_temp.key_context(array['recipes']) -> 'recipes', '[]'::jsonb, 'off: the assistant reads no recipe');
select is(pg_temp.key_context(array['recipes']) -> 'ingredients', '[]'::jsonb, 'off: and no ingredient');
select is((pg_temp.key_context(array['meals']) -> 'members') is not null, true,
  'off: the rest of the assistant''s context stays');

-- The shopping list keeps working: forgetting a tile that a recipe names. Its ON DELETE SET
-- NULL is an UPDATE of the ingredient inside the cascade, which app.module_guard_row lets
-- through only for a DELETE so far (issue #345: the guard of 20261130100000_modules.sql has to
-- let a cascade's SET NULL through as well). Marked TODO until it does.
select pg_temp.act_as_dev('papa');
select todo_start('the module guard refuses the SET NULL of a cascade (#345)');
select lives_ok($$ select api.catalog_item_delete(null, pg_temp.id('tile')) $$,
  'off: the shopping list forgets a tile a recipe names');
select todo_end();

select pg_temp.owner();
select is((select count(*)::int from app.meal_plan_entry where household_id = pg_temp.id('hh_a')), 3,
  'off: the meals are kept');
select is((select count(*)::int from app.recipe_ingredient where household_id = pg_temp.id('hh_a')), 2,
  'off: the ingredients are kept');
select ok(app.module_on(pg_temp.id('hh_b'), 'meals'), 'off in A: on in B');
select pg_temp.act_as_dev('b');
select lives_ok($$ select api.meal_set(null, jsonb_build_object('on_date', pg_temp.d(1), 'slot', 'dinner', 'free_text', 'Rösti')) $$,
  'off in A: household B plans its meals');
select is((select count(*)::int from api.meal_plan_entries), 1, 'off in A: household B reads its own');

-- ---- on again -----------------------------------------------------------------------------------
select pg_temp.act_as_dev('papa');
select lives_ok($$ select api.set_setting(null, 'module.meals', 'true') $$, 'a guardian switches Essen on again');
select is((select count(*)::int from api.meal_plan_entries), 3, 'on again: the meals are back');
select is((select title from api.recipes), 'Lasagne', 'on again: the recipe is back, unchanged');
select is((select cook_profile_id from api.meal_plan_entries where slot = 'dinner' and on_date = pg_temp.d(0)), pg_temp.id('emma'),
  'on again: with its cook');
select lives_ok($$ select api.meal_set(null, jsonb_build_object('on_date', pg_temp.d(1), 'slot', 'dinner', 'free_text', 'Pizza')) $$,
  'on again: planning works');

-- ---- deleting a member and the household while off ----------------------------------------------
select lives_ok($$ select api.set_setting(null, 'module.meals', 'false') $$, 'off once more');
select pg_temp.owner();
-- The cook's ON DELETE SET NULL, as with the tile above.
select todo_start('the module guard refuses the SET NULL of a cascade (#345)');
select lives_ok($$ delete from app.profile where id = pg_temp.id('emma') $$,
  'off: a member who cooks can be deleted');
select todo_end();
select is((select count(*)::int from app.meal_plan_entry where household_id = pg_temp.id('hh_a')), 4,
  'off: the meals stay without their cook');
select lives_ok($$ delete from app.household where id = pg_temp.id('hh_a') $$,
  'off: the household can be deleted, its meals and recipes with it');
select is((select count(*)::int from app.recipe where household_id = pg_temp.id('hh_a')), 0, 'its recipes are gone');

select * from finish();
rollback;
