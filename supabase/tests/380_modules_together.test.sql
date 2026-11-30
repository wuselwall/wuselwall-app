begin;
select plan(51);

-- The eight modules behind their switches together (ADR-024, issue #333): the module migrations
-- 20261130110000–20261130117000 and 20261130120000_modules_together.sql. Each module's own file
-- (340–375) tries its module off alone; this one tries the combinations. A household with data
-- in every module: Siri's context with each other module off in turn and with all of them off,
-- the weekly review with the chores or the meal plan off, then all eight off at once (the
-- devices read nothing of any module, the calendar works, the export keeps everything), all on
-- again (everything is back), and with all off again a member removed and the household
-- deleted.
-- Start from an empty system, whatever the database already holds (all rolled back).
delete from app.household;
delete from app.setup_token;
insert into app.setup_token (token_hash) values (encode(extensions.digest('dev-setup', 'sha256'), 'hex'));

create temp table ids (name text primary key, id uuid);
grant all on ids to public;
create temp table tok (name text primary key, token text);
grant all on tok to public;
create temp table snap (name text primary key, v jsonb);
grant all on snap to public;
-- The guarded tables, as the module migrations listed them (no device reads app.module_table).
create temp table guarded as select table_name from app.module_table;
grant all on guarded to public;

create function pg_temp.id(p_name text) returns uuid language sql stable as $$
  select i.id from ids i where i.name = p_name
$$;
create function pg_temp.token(p_name text) returns text language sql stable as $$
  select t.token from tok t where t.name = p_name
$$;
create function pg_temp.today() returns date language sql stable as $$
  select (now() at time zone 'Europe/Berlin')::date
$$;
create function pg_temp.error_hint(p_sql text) returns text language plpgsql as $$
declare v_hint text;
begin
  execute p_sql;
  return 'no error';
exception when others then
  get stacked diagnostics v_hint = pg_exception_hint;
  return v_hint;
end $$;

create function pg_temp.as_papa() returns void language plpgsql as $$
begin
  perform set_config('role', 'none', true);
  perform set_config('request.jwt.claims', jsonb_build_object('sub', pg_temp.id('papa_usr'), 'role', 'authenticated',
    'household_id', pg_temp.id('hh'), 'device_id', pg_temp.id('papa_dev'), 'device_class', 'personal')::text, true);
  perform set_config('role', 'authenticated', true);
end $$;
-- The service role, as the shortcuts and mcp Edge Functions call Siri's and the assistant's reads.
create function pg_temp.as_service() returns void language plpgsql as $$
begin
  perform set_config('role', 'none', true);
  perform set_config('request.jwt.claims', '{"role":"service_role"}', true);
  perform set_config('role', 'service_role', true);
end $$;
create function pg_temp.owner() returns void language plpgsql as $$
begin
  perform set_config('role', 'postgres', true);
  perform set_config('request.jwt.claims', '', true);
end $$;

-- A guardian's switch, as Einstellungen → Familie → Funktionen writes it.
create function pg_temp.switch(p_modules text[], p_on boolean) returns void language plpgsql as $$
declare m text;
begin
  perform pg_temp.as_papa();
  foreach m in array p_modules loop
    perform api.set_setting(null, 'module.' || m, to_jsonb(p_on));
  end loop;
end $$;
create function pg_temp.all_modules() returns text[] language sql immutable as $$
  select array['tasks', 'shopping', 'meals', 'school', 'trips', 'rituals', 'services', 'assistants']
$$;

-- What Papa's phone reads of each module, through its api views.
create function pg_temp.seen() returns jsonb language sql as $$
  select jsonb_build_object(
    'tasks', (select count(*) from api.task_instances) + (select count(*) from api.rewards),
    'shopping', (select count(*) from api.shopping_items) + (select count(*) from api.shopping_lists),
    'meals', (select count(*) from api.recipes) + (select count(*) from api.meal_plan_entries),
    'school', (select count(*) from api.schools) + (select count(*) from api.timetables)
              + (select count(*) from api.pack_items),
    'trips', (select count(*) from api.trips) + (select count(*) from api.trip_checks),
    'rituals', (select count(*) from api.table_questions) + (select count(*) from api.meal_wishes),
    'services', (select count(*) from api.service_providers),
    'assistants', (select count(*) from api.shortcut_tokens))
$$;
-- Every row of a guarded table that Papa's phone can read, whichever module guards it.
create function pg_temp.guarded_rows_seen() returns int language plpgsql as $$
declare
  t text;
  n int;
  v_total int := 0;
begin
  for t in select table_name from guarded order by table_name loop
    if has_table_privilege('authenticated', 'app.' || t, 'select') then
      execute format('select count(*) from app.%I', t) into n;
      v_total := v_total + n;
    end if;
  end loop;
  return v_total;
end $$;
-- The household's rows in the guarded tables, as the owner sees them.
create function pg_temp.guarded_rows_kept() returns int language plpgsql as $$
declare
  t text;
  n int;
  v_total int := 0;
begin
  for t in select table_name from guarded order by table_name loop
    execute format('select count(*) from app.%I where household_id = %L', t, pg_temp.id('hh')) into n;
    v_total := v_total + n;
  end loop;
  return v_total;
end $$;
-- The highlights of the weekly review, one kind per member.
create function pg_temp.review_kinds() returns text[] language sql as $$
  select coalesce(array_agg(x #>> '{highlight,kind}' order by x #>> '{highlight,kind}'), '{}')
    from jsonb_array_elements(api.week_review() -> 'members') x
$$;

-- ---- the household: Papa (guardian, phone), Max (a child), Emma (a child without account) -----
create temp table sa as
  select api.setup_household('dev-setup', 'A', 'a@example.org', 'longpassword1', 'Papa', '#111111', '123456') r;
grant all on sa to public;
insert into ids select 'hh', (r ->> 'household_id')::uuid from sa;
insert into ids select 'papa', (r ->> 'profile_id')::uuid from sa;
insert into ids select 'papa_usr', auth_user_id from app.profile where id = pg_temp.id('papa');
insert into app.device (household_id, auth_user_id, label, class, register, profile_id)
  values (pg_temp.id('hh'), pg_temp.id('papa_usr'), 'Papa-Phone', 'personal', 'adult', pg_temp.id('papa'));
insert into ids select 'papa_dev', id from app.device where label = 'Papa-Phone';
insert into app.profile (household_id, display_name, role, kind)
  values (pg_temp.id('hh'), 'Max', 'member', 'child'), (pg_temp.id('hh'), 'Emma', 'member', 'child');
insert into ids select 'max', id from app.profile where display_name = 'Max';
insert into ids select 'emma', id from app.profile where display_name = 'Emma';

-- ---- something in every module, entered by Papa while everything is on -----------------------
select pg_temp.as_papa();
-- Ämtli: a chore Papa did today, one still open for him and one for Max, a reward.
insert into ids select 'done', (api.task_create_adhoc(null, jsonb_build_object(
  'title', 'Velo putzen', 'points', 3, 'requires_verification', false,
  'assigned_profile_id', pg_temp.id('papa'))) ->> 'id')::uuid;
select api.task_complete(null, pg_temp.id('done'));
select api.task_create_adhoc(null, jsonb_build_object('title', 'Müll rausbringen', 'points', 1,
  'requires_verification', false, 'assigned_profile_id', pg_temp.id('papa')));
insert into ids select 'open', (api.task_create_adhoc(null, jsonb_build_object(
  'title', 'Blumen giessen', 'points', 2, 'requires_verification', false,
  'assigned_profile_id', pg_temp.id('max'))) ->> 'id')::uuid;
select api.reward_save(null, '{"title":"Glace","cost_points":2,"requires_approval":true}');
-- The shopping list: an item.
select api.shopping_add_item(null, 'Milch');
-- The meal plan: a recipe, cooked by Max tonight.
insert into ids select 'nudeln', (api.recipe_save(null, jsonb_build_object(
  'title', 'Nudeln', 'servings_default', 2,
  'ingredients', jsonb_build_array(jsonb_build_object('raw_name', 'Spaghetti', 'quantity', '200', 'unit', 'g'))))
  ->> 'id')::uuid;
select api.meal_set(null, jsonb_build_object('on_date', pg_temp.today(), 'slot', 'dinner',
  'recipe_id', pg_temp.id('nudeln'), 'cook_profile_id', pg_temp.id('max')));
-- The Stundenplan: Max's school, a lesson every weekday, something to bring tomorrow.
insert into ids select 'sch', (api.school_save(null, '{"name":"Grundschule am Park"}'::jsonb) ->> 'id')::uuid;
insert into ids select 'term', (api.school_term_save(null, jsonb_build_object(
  'school_id', pg_temp.id('sch'), 'name', 'Schuljahr',
  'starts_on', current_date - 30, 'ends_on', current_date + 150, 'is_current', true)) ->> 'id')::uuid;
insert into ids select 'subj', (api.subject_save(null,
  '{"name":"Töpfern","short_name":"Tö","tint":"stone"}'::jsonb) ->> 'id')::uuid;
insert into ids select 'tt', (api.timetable_save(null, jsonb_build_object(
  'profile_id', pg_temp.id('max'), 'school_id', pg_temp.id('sch'), 'term_id', pg_temp.id('term'))) ->> 'id')::uuid;
select api.timetable_lessons_set(null, pg_temp.id('tt'), (
  select jsonb_agg(jsonb_build_object('weekday', d, 'period_index', 1, 'subject_id', pg_temp.id('subj')))
    from generate_series(1, 7) d));
select api.pack_item_save(null, null, pg_temp.id('max'), pg_temp.today() + 1, 'Turnbeutel');
-- Trips: an idea with Max, and his swimming trunks to pack.
insert into ids select 'trip', (api.trip_save(null, jsonb_build_object('title', 'Meer', 'stage', 'idea',
  'member_ids', jsonb_build_array(pg_temp.id('papa'), pg_temp.id('max')))) ->> 'id')::uuid;
select api.trip_check_save(null, jsonb_build_object('trip_id', pg_temp.id('trip'), 'kind', 'pack',
  'title', 'Badehose', 'profile_id', pg_temp.id('max')));
-- The rituals: a table question, and Max's meal wish (a child wishes from a shared device).
select api.table_question_add(null, 'Welches Tier wärst du gern?');
select pg_temp.owner();
insert into app.meal_wish (household_id, profile_id, recipe_id)
  values (pg_temp.id('hh'), pg_temp.id('max'), pg_temp.id('nudeln'));
select pg_temp.as_papa();
-- Weather and maps: a provider.
select api.service_provider_set(null, 'open-meteo', '{"enabled": true, "capabilities": ["forecast"], "position": 0}');
-- Siri and the assistants: a shortcut key and an assistant key for Papa.
insert into tok select 'siri', api.shortcut_token_create(null, null, 'iPhone') ->> 'token';
insert into tok select 'ai', api.assistant_key_create(null, null, 'Claude') ->> 'token';
-- The calendar (core): an appointment tomorrow, with a countdown (a ritual).
insert into ids select 'event', (api.event_save(null, jsonb_build_object(
  'title', 'Zahnarzt', 'kind', 'appointment', 'is_all_day', false, 'importance', 'normal', 'countdown', true,
  'starts_at', ((pg_temp.today() + 1)::timestamp + interval '9 hours') at time zone 'Europe/Berlin',
  'ends_at', ((pg_temp.today() + 1)::timestamp + interval '10 hours') at time zone 'Europe/Berlin')) ->> 'id')::uuid;

-- ---- on: every module reads --------------------------------------------------------------------
select pg_temp.as_papa();
insert into snap select 'on', pg_temp.seen();
select is((select count(*)::int from snap s, jsonb_each(s.v) e where s.name = 'on' and e.value = '0'::jsonb), 0,
  'on: Papa''s phone reads every module');
insert into snap select 'on_rows', to_jsonb(pg_temp.guarded_rows_seen());
select pg_temp.as_service();
insert into snap select 'siri_on', api.shortcut_context(pg_temp.token('siri'), '{calendar,school,meals,tasks}', null, 3);
insert into snap select 'ai_on', api.mcp_context(pg_temp.token('ai'),
  '{calendar,school,meals,tasks,tasks_all,shopping,points,recipes}', null, 3);
select ok((select (v -> 'tasks') <> '[]' and (v -> 'meals') <> '[]' and (v #> '{school,timetables}') <> '[]'
                  and (v -> 'pack') <> '[]' and (v -> 'events') <> '[]' and (v ->> 'points')::int > 0
             from snap where name = 'siri_on'),
  'on: Siri reads the chores, the meals, the Stundenplan, the things to bring, the calendar and the points');
select ok((select (v -> 'lists') <> '[]' and (v -> 'shopping_items') <> '[]' and (v -> 'recipes') <> '[]'
                  and (v -> 'tasks_all') <> '[]' and (v -> 'balances') <> '[]'
             from snap where name = 'ai_on'),
  'on: the assistant reads the lists and their items, the recipes, every chore and the balances');

-- ---- Siri with one other module off at a time (assistants on) ------------------------------------
select pg_temp.switch('{tasks}', false);
select pg_temp.as_service();
select ok(coalesce(api.shortcut_context(pg_temp.token('siri'), '{tasks}', null, 3) -> 'tasks', '[]') = '[]'
          and (api.shortcut_context(pg_temp.token('siri'), '{tasks}', null, 3) ->> 'points')::int = 0,
  'Ämtli off: Siri reads no chore and 0 points');
select ok(not (api.mcp_context(pg_temp.token('ai'), '{tasks_all,points}', null, 3) ?| array['tasks_all', 'balances']),
  'Ämtli off: the assistant reads no chore and no balance');
select ok(api.mcp_context(pg_temp.token('ai'), '{shopping,recipes}', null, 3) -> 'lists' <> '[]'
          and api.mcp_context(pg_temp.token('ai'), '{shopping,recipes}', null, 3) -> 'recipes' <> '[]',
  'Ämtli off: the shopping list and the recipes are still there');
select pg_temp.switch('{tasks}', true);

select pg_temp.switch('{shopping}', false);
select pg_temp.as_service();
insert into snap select 'ai_no_shopping', api.mcp_context(pg_temp.token('ai'), '{shopping}', null, 3);
select is((select v -> 'lists' from snap where name = 'ai_no_shopping'), '[]'::jsonb,
  'shopping off: the assistant reads no list');
select is((select (v -> 'shopping_items') || (v -> 'shopping_categories') from snap where name = 'ai_no_shopping'),
  '[]'::jsonb, 'shopping off: and no item or category, with the keys kept');
select is(api.shortcut_context(pg_temp.token('siri'), '{}', null, 1) -> 'lists', '[]'::jsonb,
  'shopping off: Siri''s context has no list either');
select ok(api.shortcut_context(pg_temp.token('siri'), '{tasks,meals}', null, 3) -> 'tasks' <> '[]'
          and api.shortcut_context(pg_temp.token('siri'), '{tasks,meals}', null, 3) -> 'meals' <> '[]',
  'shopping off: the chores and the meals are still there');
select pg_temp.switch('{shopping}', true);

select pg_temp.switch('{meals}', false);
select pg_temp.as_service();
select is(api.shortcut_context(pg_temp.token('siri'), '{meals}', null, 3) -> 'meals', '[]'::jsonb,
  'meals off: Siri reads no meal');
select is((api.mcp_context(pg_temp.token('ai'), '{recipes}', null, 3) -> 'recipes')
          || (api.mcp_context(pg_temp.token('ai'), '{recipes}', null, 3) -> 'ingredients'), '[]'::jsonb,
  'meals off: the assistant reads no recipe or ingredient');
select ok(api.shortcut_context(pg_temp.token('siri'), '{tasks}', null, 3) -> 'tasks' <> '[]'
          and api.mcp_context(pg_temp.token('ai'), '{shopping}', null, 3) -> 'lists' <> '[]',
  'meals off: the chores and the shopping list are still there');
select pg_temp.switch('{meals}', true);

select pg_temp.switch('{school}', false);
select pg_temp.as_service();
select is((select (c #> '{school,timetables}') || (c #> '{school,lessons}') || (c #> '{school,subjects}') || (c -> 'pack')
             from (select api.shortcut_context(pg_temp.token('siri'), '{school}', null, 3) c) x), '[]'::jsonb,
  'school off: Siri reads no timetable, lesson, subject or thing to bring');
select ok(api.shortcut_context(pg_temp.token('siri'), '{meals,tasks}', null, 3) -> 'meals' <> '[]',
  'school off: the meals are still there');
select pg_temp.switch('{school}', true);

select pg_temp.switch('{trips,rituals,services}', false);
select pg_temp.as_service();
select is((select jsonb_agg(e ->> 'title') from jsonb_array_elements(
             api.shortcut_context(pg_temp.token('siri'), '{calendar}', null, 3) -> 'events') e),
  '["Zahnarzt"]'::jsonb, 'trips, rituals and services off: Siri still reads the calendar');
select is((select bool_or((e ->> 'countdown')::boolean) from jsonb_array_elements(
             api.shortcut_context(pg_temp.token('siri'), '{calendar}', null, 3) -> 'events') e),
  false, 'rituals off: the appointment shows no countdown');
select pg_temp.switch('{trips,rituals,services}', true);

-- ---- Siri with every other module off at once ----------------------------------------------------
select pg_temp.switch('{tasks,shopping,meals,school,trips,rituals,services}', false);
select pg_temp.as_service();
insert into snap select 'siri_off', api.shortcut_context(pg_temp.token('siri'), '{calendar,school,meals,tasks}', null, 3);
insert into snap select 'ai_off', api.mcp_context(pg_temp.token('ai'),
  '{calendar,school,meals,tasks,tasks_all,shopping,points,recipes}', null, 3);
select is((select array_agg(k order by k) from snap, jsonb_object_keys(v) k where name = 'siri_off'),
          (select array_agg(k order by k) from snap, jsonb_object_keys(v) k
            where name = 'siri_on' and k <> 'tasks'),
  'all off: Siri''s answer keeps its shape (Ämtli''s part is left out, as with Ämtli off alone)');
select is((select array_agg(k order by k) from snap, jsonb_object_keys(v) k where name = 'ai_off'),
          (select array_agg(k order by k) from snap, jsonb_object_keys(v) k
            where name = 'ai_on' and k not in ('tasks', 'tasks_all', 'balances', 'ledger', 'streaks')),
  'all off: so does the assistant''s');
select is((select (v -> 'meals') || (v #> '{school,timetables}') || (v #> '{school,subjects}') || (v -> 'pack')
                  || (v -> 'lists')
             from snap where name = 'siri_off'), '[]'::jsonb,
  'all off: Siri reads no meal, no Stundenplan, nothing to bring and no list');
select is((select (v ->> 'points')::int from snap where name = 'siri_off'), 0, 'all off: and 0 points');
select is((select (v -> 'meals') || (v -> 'lists') || (v -> 'shopping_items') || (v -> 'shopping_categories')
                  || (v -> 'recipes') || (v -> 'ingredients') || (v #> '{school,lessons}')
             from snap where name = 'ai_off'), '[]'::jsonb,
  'all off: the assistant reads no meal, list, item, category, recipe or lesson');
select is((select jsonb_array_length(v -> 'events') from snap where name = 'ai_off'), 1,
  'all off: the calendar is still read');

-- And the assistants off too: every key is refused.
select pg_temp.switch('{assistants}', false);
select pg_temp.as_service();
select is(pg_temp.error_hint(format($$ select api.shortcut_context(%L, '{}', null, 1) $$, pg_temp.token('siri'))),
  'module_off', 'all eight off: Siri''s key is refused');
select is(api.assistants_off(pg_temp.token('siri'), 'shortcut'), 'de-DE',
  'and the shortcuts function is told to say so in the family''s language');
select pg_temp.switch(pg_temp.all_modules(), true);

-- ---- the weekly review with the chores or the meal plan off --------------------------------------
select pg_temp.as_papa();
select ok((api.week_review() ->> 'chores_done')::int >= 1 and jsonb_array_length(api.week_review() -> 'meals') = 1,
  'on: the weekly review counts the chores and lists the meal');
select ok(pg_temp.review_kinds() && array['all_done', 'helped'] and 'cooked' = any(pg_temp.review_kinds()),
  'on: a chore highlight for Papa and "cooked" for Max');
select pg_temp.switch('{tasks}', false);
select is((api.week_review() ->> 'chores_done')::int, 0, 'Ämtli off: the review counts no chore');
select ok(not (pg_temp.review_kinds() && array['badge', 'streak', 'reward', 'all_done', 'helped'])
          and 'cooked' = any(pg_temp.review_kinds()) and jsonb_array_length(api.week_review() -> 'meals') = 1,
  'Ämtli off: no chore highlight, the meal plan''s parts are kept');
select pg_temp.switch('{tasks}', true);
select pg_temp.switch('{meals}', false);
select is(api.week_review() -> 'meals', '[]'::jsonb, 'meals off: the review lists no meal');
select ok(not (pg_temp.review_kinds() && array['wish', 'cooked'])
          and (api.week_review() ->> 'chores_done')::int >= 1 and pg_temp.review_kinds() && array['all_done', 'helped'],
  'meals off: no meal highlight, the chores are kept');
select pg_temp.switch('{tasks}', false);
select ok((api.week_review() ->> 'chores_done')::int = 0 and api.week_review() -> 'meals' = '[]'
          and pg_temp.review_kinds() <@ array['here'],
  'Ämtli and meals off: the review is left with "here" for everyone');
select pg_temp.switch('{rituals}', false);
select is(api.week_review(), null, 'rituals off: there is no weekly review');
select pg_temp.switch(pg_temp.all_modules(), true);

-- ---- all eight off --------------------------------------------------------------------------------
select pg_temp.switch(pg_temp.all_modules(), false);
select is((select count(*)::int from app.household_setting
            where household_id = pg_temp.id('hh') and key like 'module.%' and value = 'false'::jsonb), 8,
  'a guardian switches all eight modules off');
select is(pg_temp.seen(), (select jsonb_object_agg(k, 0) from unnest(pg_temp.all_modules()) k),
  'all off: Papa''s phone reads nothing of any module');
select is(pg_temp.guarded_rows_seen(), 0, 'all off: no row of any guarded table');
select is(api.week_review(), null, 'all off: no weekly review');
select is(jsonb_array_length(api.board_week() -> 'open_tasks'), 0, 'all off: the wall counts no open chore');
select is((select count(*)::int from api.events where id = pg_temp.id('event')), 1,
  'all off: the calendar reads its appointment');
select is(pg_temp.error_hint($$ select api.event_save(null, jsonb_build_object(
  'title', 'Elternabend', 'kind', 'appointment', 'is_all_day', true, 'importance', 'normal',
  'start_date', pg_temp.today() + 2, 'end_date', pg_temp.today() + 2)) $$), 'no error',
  'all off: and saves a new one');
select is(pg_temp.error_hint($$ select api.getting_started(null) $$), 'no error',
  'all off: Today''s getting-started card answers');
select is((select string_agg(t || ':' || (n > 0)::text, ',' order by t)
             from (select t, jsonb_array_length(api.household_export_page(null, t, null, 1000) -> 'rows') n
                     from unnest(array['task_instance', 'reward', 'shopping_item', 'recipe', 'meal_plan_entry',
                                       'school', 'timetable', 'pack_item', 'trip', 'trip_check', 'table_question',
                                       'meal_wish', 'service_provider', 'shortcut_token']) t) x),
  'meal_plan_entry:true,meal_wish:true,pack_item:true,recipe:true,reward:true,school:true,service_provider:true,'
  'shopping_item:true,shortcut_token:true,table_question:true,task_instance:true,timetable:true,trip:true,'
  'trip_check:true',
  'all off: the export carries every module''s data');
select pg_temp.owner();
insert into snap select 'kept', to_jsonb(pg_temp.guarded_rows_kept());
select cmp_ok((select v::int from snap where name = 'kept'), '>', 0, 'all off: the data is kept');

-- ---- all on again -------------------------------------------------------------------------------
select pg_temp.switch(pg_temp.all_modules(), true);
select is(pg_temp.seen(), (select v from snap where name = 'on'), 'on again: every module reads as before');
select is(pg_temp.guarded_rows_seen(), (select v::int from snap where name = 'on_rows'),
  'on again: every row of every guarded table is back');
select pg_temp.as_service();
select is(api.shortcut_context(pg_temp.token('siri'), '{calendar,school,meals,tasks}', null, 3)
            - 'window' - 'household' - 'events',
          (select v - 'window' - 'household' - 'events' from snap where name = 'siri_on'),
  'on again: Siri reads what it read before');

-- ---- all off again: a member leaves, another is removed, the household is deleted -------------------
select pg_temp.switch(pg_temp.all_modules(), false);
select is(pg_temp.error_hint(format($$ select api.member_deactivate(null, %L) $$, pg_temp.id('emma'))), 'no error',
  'all off: a member is taken out of the family');
select pg_temp.owner();
-- Max has a chore, cooks a meal, has a timetable and something to bring, goes on the trip with
-- swimming trunks to pack and wished a meal: removing him clears or takes along rows of five
-- guarded modules.
select lives_ok(format($$ delete from app.profile where id = %L $$, pg_temp.id('max')),
  'all off: a member with rows in every module is removed');
select is((select count(*)::int from app.trip_member where profile_id = pg_temp.id('max'))
          + (select count(*)::int from app.timetable where profile_id = pg_temp.id('max'))
          + (select count(*)::int from app.pack_item where profile_id = pg_temp.id('max')), 0,
  'and his rows went with him');
select lives_ok(format($$ delete from app.household where id = %L $$, pg_temp.id('hh')),
  'all off: the household can be deleted');
select is(pg_temp.guarded_rows_kept(), 0, 'and nothing of it is left in any guarded table');

select * from finish();
rollback;
