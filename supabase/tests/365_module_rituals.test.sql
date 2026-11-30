begin;
select plan(61);

-- Rituale behind its switch (ADR-024, issue #351), migrations/20261130115000_module_rituals.sql:
-- the module's tables are guarded, the calendar's ritual flags read false, the look-back answers
-- null, and the meal plan and the calendar keep working for a family that switched it off.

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

create function pg_temp.id(p_name text) returns uuid language sql as $$
  select id from ids where name = p_name
$$;

create function pg_temp.act_as_dev(p_name text) returns void language plpgsql as $$
declare d devs;
begin
  select * into d from devs where name = p_name;
  perform set_config('request.jwt.claims', jsonb_build_object('sub', d.usr, 'role', 'authenticated',
    'household_id', d.hh, 'device_id', d.dev, 'device_class', d.cls)::text, true);
  perform set_config('role', 'authenticated', true);
end $$;

-- Day p_n of next week (0 is its Monday): planned meals stay in api.meal_wishes and the
-- look-back whatever day the suite runs on.
create function pg_temp.d(p_n int) returns date language sql as $$
  select date_trunc('week', current_date)::date + 7 + p_n
$$;

-- The owner, without a device: what a job or the export sees.
create function pg_temp.owner() returns void language plpgsql as $$
begin
  perform set_config('role', 'postgres', true);
  perform set_config('request.jwt.claims', '', true);
end $$;

-- The hint a statement fails with, or null when it succeeds.
create function pg_temp.error_hint(p_sql text) returns text language plpgsql as $$
declare v_hint text;
begin
  execute p_sql;
  return null;
exception when others then
  get stacked diagnostics v_hint = pg_exception_hint;
  return v_hint;
end $$;

-- ---- household A: Papa (guardian, personal phone), Emma (child) on a shared iPad -------------
create temp table sa as
  select api.setup_household('dev-setup', 'A', 'a@example.org', 'longpassword1', 'Papa', '#7B3FE4', '123456') r;
grant all on sa to public;
insert into ids select 'hh_a', (r ->> 'household_id')::uuid from sa;
insert into app.profile (household_id, display_name, role, kind)
  select (r ->> 'household_id')::uuid, 'Emma', 'member', 'child' from sa;
insert into ids select lower(p.display_name), p.id from app.profile p where p.household_id = pg_temp.id('hh_a');

insert into users values ('ipad', app.create_auth_user('ipad@devices.invalid', 'x1234567890'));
insert into app.device (household_id, auth_user_id, label, class, register, profile_id)
  select pg_temp.id('hh_a'), p.auth_user_id, 'A-Phone', 'personal', 'adult', p.id
    from app.profile p where p.id = pg_temp.id('papa');
insert into app.device (household_id, auth_user_id, label, class, register)
  select pg_temp.id('hh_a'), usr, 'iPad', 'shared', 'kid' from users where name = 'ipad';
insert into devs
  select 'papa', d.auth_user_id, d.id, d.household_id, 'personal' from app.device d where d.label = 'A-Phone'
  union all
  select 'ipad', u.usr, d.id, d.household_id, 'shared' from app.device d join users u on u.usr = d.auth_user_id where u.name = 'ipad';

-- ---- household B, made by hand ---------------------------------------------------------------
insert into app.household (name) values ('B');
insert into ids select 'hh_b', id from app.household where name = 'B';
insert into users select 'b', app.create_auth_user('b@example.org', 'longpassword1');
insert into app.profile (household_id, display_name, role, auth_user_id)
  select pg_temp.id('hh_b'), 'B', 'guardian', usr from users where name = 'b';
insert into ids select 'b', id from app.profile where display_name = 'B';
insert into app.device (household_id, auth_user_id, label, class, register, profile_id)
  select pg_temp.id('hh_b'), u.usr, 'B-Phone', 'personal', 'adult', p.id
    from users u join app.profile p on p.auth_user_id = u.usr where u.name = 'b';
insert into devs
  select 'b', u.usr, d.id, d.household_id, 'personal' from app.device d join users u on u.usr = d.auth_user_id
   where u.name = 'b';
insert into app.recipe (household_id, title) values (pg_temp.id('hh_a'), 'Pfannkuchen');
insert into ids select 'pancakes', id from app.recipe where title = 'Pfannkuchen';

-- ================================================================ the module's tables
select is((select string_agg(table_name, ',' order by table_name) from app.module_table where module = 'rituals'),
  'meal_wish,table_question,tradition_meal', 'three tables belong to the rituals');

-- ================================================================ on: unchanged
select pg_temp.act_as_dev('ipad');
select is(pg_temp.error_hint(format($q$ select api.meal_wish_set(%L, %L) $q$, pg_temp.id('emma'), pg_temp.id('pancakes'))),
  null, 'on: a child wishes a recipe');
select is(pg_temp.error_hint(format($q$ select api.meal_wish_set(%L, null, 'Suppe') $q$, pg_temp.id('emma'))),
  null, 'on: and changes the wish');
select is(pg_temp.error_hint(format($q$ select api.table_question_add(%L, 'Welches Tier wärst du gern?') $q$, pg_temp.id('emma'))),
  null, 'on: a member adds a table question');
select pg_temp.act_as_dev('papa');
select is(pg_temp.error_hint($q$ select api.table_question_hide(null, 'de:q-0001') $q$), null,
  'on: a guardian hides a bundled question');
select is((select count(*)::int from api.table_questions), 2, 'on: both questions read');
select is((select count(*)::int from api.meal_wishes), 1, 'on: the wish reads');
create temp table ev as select api.event_save(null, jsonb_build_object(
  'title', 'Pizzaabend', 'kind', 'appointment', 'is_all_day', false,
  'starts_at', '2026-12-04T17:00:00Z', 'ends_at', '2026-12-04T19:00:00Z', 'rrule', 'FREQ=WEEKLY',
  'importance', 'normal', 'tradition', true, 'countdown', true, 'icon_key', 'pizza',
  'tradition_meal', jsonb_build_object('slot', 'dinner', 'free_text', 'Pizza'))) r;
grant all on ev to public;
insert into ids select 'pizza_night', (r ->> 'id')::uuid from ev;
select is((select countdown || ' ' || tradition || ' ' || importance || ' ' || (tradition_meal ->> 'title')
             from api.events where id = pg_temp.id('pizza_night')),
  'true true key Pizza', 'on: an event carries its countdown, its tradition and its meal');
select ok(api.week_review(pg_temp.d(0)) is not null, 'on: the look-back answers');
-- A meal of next week, cooked by Papa; Suppe planned onto Tuesday's dinner, Eis onto Wednesday's,
-- and Kuchen still open.
select api.meal_set(null, jsonb_build_object('on_date', pg_temp.d(1), 'slot', 'lunch', 'free_text', 'Linsen',
  'cook_profile_id', pg_temp.id('papa')));
select is(pg_temp.error_hint(format($q$ select api.meal_wish_plan(null, %L, %L, 'dinner') $q$,
  (select id from api.meal_wishes where title = 'Suppe'), pg_temp.d(1))), null, 'on: a guardian plans the wish');
select pg_temp.act_as_dev('ipad');
select api.meal_wish_set(pg_temp.id('emma'), null, 'Eis');
select pg_temp.act_as_dev('papa');
select api.meal_wish_plan(null, (select id from api.meal_wishes where title = 'Eis'), pg_temp.d(2), 'dinner');
select pg_temp.act_as_dev('ipad');
select api.meal_wish_set(pg_temp.id('emma'), null, 'Kuchen');
select is((select string_agg(title || ':' || status, ',' order by title) from api.meal_wishes),
  'Eis:planned,Kuchen:open,Suppe:planned', 'on: two wishes planned, one open');

select pg_temp.act_as_dev('b');
select is(pg_temp.error_hint(format($q$ select api.table_question_add(%L, 'Was war heute lustig?') $q$, pg_temp.id('b'))),
  null, 'household B adds a question of its own');

-- ================================================================ a guardian switches the rituals off
select pg_temp.act_as_dev('papa');
select lives_ok($$ select api.set_setting(null, 'module.rituals', 'false') $$, 'a guardian switches the rituals off');
select ok(not app.module_on('rituals'), 'off: module_on says so');

-- ---- off: the household's devices read nothing of it ----------------------------------------
select is((select count(*)::int from api.meal_wishes), 0, 'off: no wish reads');
select is((select count(*)::int from api.table_questions), 0, 'off: no table question reads');
select is((select count(*)::int from app.tradition_meal), 0, 'off: no tradition meal reads');
select is((select countdown || ' ' || tradition || ' ' || coalesce(tradition_meal ->> 'title', '-') || ' ' || icon_key
             from api.events where id = pg_temp.id('pizza_night')),
  'false false - pizza', 'off: the event shows no countdown, tradition or meal, and keeps its picture');
select is(api.week_review(pg_temp.d(0)), null, 'off: the look-back answers null, not an error');
select pg_temp.act_as_dev('ipad');
select is((select count(*)::int from api.meal_wishes), 0, 'off: the child''s iPad reads no wish either');

-- ---- off: every kind of write is refused ----------------------------------------------------
select is(pg_temp.error_hint(format($q$ select api.meal_wish_set(%L, null, 'Pizza') $q$, pg_temp.id('emma'))),
  'module_off', 'off: a new wish is refused');
create temp table wishes as select id, free_text from app.meal_wish where false;
grant all on wishes to public;
select pg_temp.owner();
insert into wishes select id, free_text from app.meal_wish where household_id = pg_temp.id('hh_a');
select pg_temp.act_as_dev('papa');
select is(pg_temp.error_hint(format($q$ select api.meal_wish_withdraw(null, %L) $q$,
  (select id from wishes where free_text = 'Kuchen'))), 'module_off', 'off: withdrawing a wish is refused');
select is(pg_temp.error_hint(format($q$ select api.meal_wish_plan(null, %L, %L, 'dinner') $q$,
  (select id from wishes where free_text = 'Kuchen'), pg_temp.d(3))), 'module_off', 'off: planning a wish is refused');
select is((select count(*)::int from api.meal_plan_entries where on_date = pg_temp.d(3)), 0,
  'and the meal it would have planned is not there');
select is(pg_temp.error_hint($q$ select api.table_question_add(null, 'Noch eine?') $q$), 'module_off',
  'off: adding a question is refused');
select is(pg_temp.error_hint($q$ select api.table_question_hide(null, 'de:q-0002') $q$), 'module_off',
  'off: hiding a bundled question is refused');
select is(pg_temp.error_hint($q$ select api.table_question_hide(null, 'de:q-0001', false) $q$), 'module_off',
  'off: showing a hidden question again is refused');

-- ---- off: the calendar and the meal plan keep working ---------------------------------------
select is(pg_temp.error_hint(format($q$ select api.event_save(null, jsonb_build_object('id', %L, 'title', 'Pizzaabend!',
  'kind', 'appointment', 'is_all_day', false, 'starts_at', '2026-12-04T17:00:00Z', 'ends_at', '2026-12-04T19:00:00Z',
  'rrule', 'FREQ=WEEKLY', 'importance', 'normal', 'icon_key', 'pizza', 'countdown', false, 'tradition', false,
  'tradition_meal', null)) $q$, pg_temp.id('pizza_night'))), null,
  'off: the event saves with the values the app read');
select is((select title || ' ' || importance from api.events where id = pg_temp.id('pizza_night')),
  'Pizzaabend! normal', 'off: the change is saved, and the tradition no longer forces a key appointment');
select pg_temp.owner();
select is((select e.countdown || ' ' || e.tradition || ' ' || m.free_text
             from app.event e join app.tradition_meal m on m.event_id = e.id where e.id = pg_temp.id('pizza_night')),
  'true true Pizza', 'off: the stored countdown, tradition and meal are kept');
select pg_temp.act_as_dev('papa');
select is(pg_temp.error_hint($q$ select api.event_save(null, jsonb_build_object('title', 'Neu',
  'kind', 'appointment', 'is_all_day', true, 'start_date', '2026-12-10', 'end_date', '2026-12-10',
  'countdown', true, 'tradition', true, 'tradition_meal', jsonb_build_object('slot', 'dinner', 'free_text', 'Raclette'))) $q$),
  null, 'off: an older app''s new event with ritual keys saves');
select pg_temp.owner();
select is((select e.countdown::text || ' ' || e.tradition::text || ' ' ||
                  (select count(*) from app.tradition_meal m where m.event_id = e.id)::text
             from app.event e where e.title = 'Neu'),
  'false false 0', 'off: without its ritual keys');

select pg_temp.act_as_dev('papa');
select is(pg_temp.error_hint(format($q$ select api.meal_move(null, %L, 'lunch', %L, 'dinner') $q$, pg_temp.d(1), pg_temp.d(1))),
  null, 'off: a meal swaps with a wished one');
select pg_temp.owner();
select is((select status || ' ' || (meal_plan_entry_id is null)::text from app.meal_wish where free_text = 'Suppe'),
  'open true', 'and the wish goes back to the child, as when a meal changes');
select pg_temp.act_as_dev('papa');
select is(pg_temp.error_hint(format($q$ select api.meal_set(null, jsonb_build_object('on_date', %L,
  'slot', 'dinner', 'free_text', 'Gratin')) $q$, pg_temp.d(2))), null, 'off: a wished meal changes');
select pg_temp.owner();
select is((select status || ' ' || (meal_plan_entry_id is null)::text from app.meal_wish where free_text = 'Eis'),
  'open true', 'and its wish goes back to the child, as it always does');
select pg_temp.act_as_dev('papa');
select is(pg_temp.error_hint(format($q$ select api.recipe_delete(null, %L) $q$, pg_temp.id('pancakes'))), null,
  'off: a recipe that a wish once named is deleted');
select is(pg_temp.error_hint(format($q$ select api.meal_clear(null, %L, 'dinner') $q$, pg_temp.d(2))), null,
  'off: a meal is cleared');
select is(pg_temp.error_hint(format($q$ select api.member_update(null, %L, p_birthday => '2018-04-01') $q$, pg_temp.id('emma'))),
  null, 'off: a birthday is still set (birthdays are core)');

-- ---- off: the export and the other household -----------------------------------------------
select pg_temp.owner();
select is((select count(*)::int from app.table_question where household_id = pg_temp.id('hh_a')), 2,
  'off: the questions are kept');
select is((select count(*)::int from app.meal_wish where household_id = pg_temp.id('hh_a')), 3,
  'off: the wishes are kept');
select throws_ok(format($q$ insert into app.table_question (household_id, text) values (%L, 'Job') $q$, pg_temp.id('hh_a')),
  'P0001', 'WW-MOD-001 module rituals is switched off', 'off: a job''s write for this household is refused too');
select pg_temp.act_as_dev('b');
select ok(app.module_on('rituals'), 'household B''s rituals are on');
select is((select count(*)::int from api.table_questions), 1, 'household B reads its question');
select is(pg_temp.error_hint(format($q$ select api.table_question_add(%L, 'Und morgen?') $q$, pg_temp.id('b'))),
  null, 'household B writes');
select ok(api.week_review(pg_temp.d(0)) is not null, 'household B has its look-back');

-- ================================================================ the look-back follows its sources
select pg_temp.act_as_dev('papa');
select lives_ok($$ select api.set_setting(null, 'module.rituals', 'true') $$, 'a guardian switches the rituals on again');
select is(jsonb_array_length(api.week_review(pg_temp.d(0)) -> 'meals'), 2, 'on again: the look-back lists the week''s meals');
select ok(api.week_review(pg_temp.d(0))::text like '%cooked%', 'and who cooked');
select api.set_setting(null, 'module.meals', 'false');
select is(api.week_review(pg_temp.d(0)) -> 'meals', '[]'::jsonb, 'with the meal plan off it lists no meals');
select ok(not (api.week_review(pg_temp.d(0))::text like '%cooked%'), 'nor who cooked');
select api.set_setting(null, 'module.meals', 'true');
-- A chore of next week, done.
select pg_temp.owner();
insert into app.task_instance (household_id, title, points, kind, due_on, opens_on, closes_on,
                               assigned_profile_id, status, completed_by_profile_id, completed_at)
  values (pg_temp.id('hh_a'), 'Tisch decken', 1, 'duty', pg_temp.d(1), pg_temp.d(1), pg_temp.d(1),
          pg_temp.id('emma'), 'done', pg_temp.id('emma'), now());
select pg_temp.act_as_dev('papa');
select is((api.week_review(pg_temp.d(0)) ->> 'chores_done')::int, 1, 'the look-back counts the chores done');
select api.set_setting(null, 'module.tasks', 'false');
select is((api.week_review(pg_temp.d(0)) ->> 'chores_done')::int, 0, 'with Ämtli off it counts none');
select ok(not (api.week_review(pg_temp.d(0))::text like '%all_done%'), 'and names no day with every chore done');
select api.set_setting(null, 'module.tasks', 'true');

-- ================================================================ on again: everything is back
select is((select count(*)::int from api.table_questions), 2, 'on again: the questions are back');
select is((select count(*)::int from api.meal_wishes), 3, 'on again: the wishes are back');
select is((select countdown || ' ' || tradition || ' ' || (tradition_meal ->> 'title')
             from api.events where id = pg_temp.id('pizza_night')),
  'true true Pizza', 'on again: the event''s countdown, tradition and meal are back');
select is(pg_temp.error_hint($q$ select api.table_question_add(null, 'Und jetzt?') $q$), null,
  'on again: writing works');

-- ================================================================ deleting a household while off
select pg_temp.owner();
insert into app.household_setting (household_id, key, value) values (pg_temp.id('hh_b'), 'module.rituals', 'false');
select ok(not app.module_on(pg_temp.id('hh_b'), 'rituals'), 'household B switched the rituals off');
select lives_ok(format($q$ delete from app.household where id = %L $q$, pg_temp.id('hh_b')),
  'a household with the rituals off is deleted, with its questions and wishes');
select is((select count(*)::int from app.table_question where household_id = pg_temp.id('hh_b'))
          + (select count(*)::int from app.meal_wish where household_id = pg_temp.id('hh_b')), 0,
  'nothing of it is left');

select * from finish();
rollback;
