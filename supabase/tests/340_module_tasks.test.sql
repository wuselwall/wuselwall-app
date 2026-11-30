begin;
select plan(62);

-- Ämtli behind its switch (ADR-024), migrations/20261130110000_module_tasks.sql: on, nothing
-- changes; switched off by a guardian, the devices read nothing, every kind of write is refused,
-- the jobs, Siri, the assistants and the weekly review leave the household out, the export keeps
-- everything and household B goes on; on again, everything is back; a household with Ämtli off
-- can still be deleted.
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

create function pg_temp.id(p_name text) returns uuid language sql stable as $$
  select i.id from ids i where i.name = p_name
$$;
create function pg_temp.token(p_name text) returns text language sql stable as $$
  select t.token from tok t where t.name = p_name
$$;
create function pg_temp.today() returns date language sql stable as $$
  select (now() at time zone 'Europe/Berlin')::date
$$;

create function pg_temp.act_as(p_sub uuid, p_household uuid, p_device uuid) returns void language plpgsql as $$
begin
  perform set_config('role', 'none', true);
  perform set_config('request.jwt.claims', jsonb_build_object('sub', p_sub, 'role', 'authenticated',
    'household_id', p_household, 'device_id', p_device, 'device_class', 'personal')::text, true);
  perform set_config('role', 'authenticated', true);
end $$;
create function pg_temp.as_papa() returns void language sql as $$
  select pg_temp.act_as(pg_temp.id('papa_usr'), pg_temp.id('hh_a'), pg_temp.id('papa_dev'))
$$;
create function pg_temp.as_emma() returns void language sql as $$
  select pg_temp.act_as(pg_temp.id('emma_usr'), pg_temp.id('hh_a'), pg_temp.id('emma_dev'))
$$;
create function pg_temp.as_bea() returns void language sql as $$
  select pg_temp.act_as(pg_temp.id('bea_usr'), pg_temp.id('hh_b'), pg_temp.id('bea_dev'))
$$;
-- The service role, as the Edge Functions call the jobs, Siri and the assistants.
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

-- What a device of the household reads of the module, view by view.
create function pg_temp.seen() returns jsonb language sql as $$
  select jsonb_build_object(
    'definitions', (select count(*) from api.task_definitions),
    'instances', (select count(*) from api.task_instances),
    'ledger', (select count(*) from api.point_transactions),
    'points', (select coalesce(sum(balance), 0) from api.point_balances),
    'rewards', (select count(*) from api.rewards),
    'redemptions', (select count(*) from api.reward_redemptions),
    'streaks', (select count(*) from api.streaks),
    'badges', (select count(*) from api.badge_definitions),
    'awards', (select count(*) from api.badge_awards))
$$;

-- The rows of household A in the module's tables, as the owner sees them.
create function pg_temp.kept() returns jsonb language sql as $$
  select jsonb_build_object(
    'definitions', (select count(*) from app.task_definition where household_id = pg_temp.id('hh_a')),
    'instances', (select count(*) from app.task_instance where household_id = pg_temp.id('hh_a')),
    'ledger', (select count(*) from app.point_transaction where household_id = pg_temp.id('hh_a')),
    'rewards', (select count(*) from app.reward where household_id = pg_temp.id('hh_a')),
    'redemptions', (select count(*) from app.reward_redemption where household_id = pg_temp.id('hh_a')),
    'streaks', (select count(*) from app.streak where household_id = pg_temp.id('hh_a')),
    'badges', (select count(*) from app.badge_definition where household_id = pg_temp.id('hh_a')),
    'awards', (select count(*) from app.badge_award where household_id = pg_temp.id('hh_a')),
    'closed', (select count(*) from app.tasks_day_closed where household_id = pg_temp.id('hh_a')))
$$;

-- ---- household A: Papa (guardian) and Emma (a child), each with a phone; B with Bea ----------
create temp table sa as
  select api.setup_household('dev-setup', 'A', 'a@example.org', 'longpassword1', 'Papa', '#111111', '123456') r;
grant all on sa to public;
insert into ids select 'hh_a', (r ->> 'household_id')::uuid from sa;
insert into ids select 'papa', (r ->> 'profile_id')::uuid from sa;
insert into ids select 'papa_usr', auth_user_id from app.profile where id = pg_temp.id('papa');
insert into app.device (household_id, auth_user_id, label, class, register, profile_id)
  values (pg_temp.id('hh_a'), pg_temp.id('papa_usr'), 'Papa-Phone', 'personal', 'adult', pg_temp.id('papa'));
insert into ids select 'papa_dev', id from app.device where label = 'Papa-Phone';

insert into ids values ('emma_usr', app.create_auth_user('emma@example.org', 'longpassword1'));
insert into app.profile (household_id, display_name, role, kind, auth_user_id)
  values (pg_temp.id('hh_a'), 'Emma', 'member', 'child', pg_temp.id('emma_usr'));
insert into ids select 'emma', id from app.profile where display_name = 'Emma';
insert into app.device (household_id, auth_user_id, label, class, register, profile_id)
  values (pg_temp.id('hh_a'), pg_temp.id('emma_usr'), 'Emma-Phone', 'personal', 'kid', pg_temp.id('emma'));
insert into ids select 'emma_dev', id from app.device where label = 'Emma-Phone';

insert into app.household (name) values ('B');
insert into ids select 'hh_b', id from app.household where name = 'B';
insert into ids values ('bea_usr', app.create_auth_user('bea@example.org', 'longpassword1'));
insert into app.profile (household_id, display_name, role, auth_user_id)
  values (pg_temp.id('hh_b'), 'Bea', 'guardian', pg_temp.id('bea_usr'));
insert into ids select 'bea', id from app.profile where display_name = 'Bea';
insert into app.device (household_id, auth_user_id, label, class, register, profile_id)
  values (pg_temp.id('hh_b'), pg_temp.id('bea_usr'), 'Bea-Phone', 'personal', 'adult', pg_temp.id('bea'));
insert into ids select 'bea_dev', id from app.device where label = 'Bea-Phone';
-- B: a daily chore, and an open task whose window closed yesterday (the night expires it).
insert into app.task_definition (household_id, title, kind, points, rrule, assignment)
  values (pg_temp.id('hh_b'), 'B daily', 'duty', 1, 'FREQ=DAILY', 'open');
insert into ids select 'def_b', id from app.task_definition where title = 'B daily';
insert into app.task_instance (household_id, title, points, kind, due_on, opens_on, closes_on, assigned_profile_id)
  values (pg_temp.id('hh_b'), 'B late', 1, 'duty', pg_temp.today() - 1, pg_temp.today() - 1, pg_temp.today() - 1,
          pg_temp.id('bea'));
insert into ids select 'late_b', id from app.task_instance where title = 'B late';

-- ---- on: the household uses Ämtli ------------------------------------------------------------
select is((select count(*)::int from app.module_table where module = 'tasks'), 9, 'nine tables follow Ämtli''s switch');

select pg_temp.as_papa();
select lives_ok($$ select api.tasks_seed_starter(null) $$, 'on: the starter chores are added');
insert into ids select 'adhoc_done', (api.task_create_adhoc(null, jsonb_build_object(
  'title', 'Velo putzen', 'points', 3, 'requires_verification', false, 'assigned_profile_id', pg_temp.id('emma'))) ->> 'id')::uuid;
insert into ids select 'adhoc_open', (api.task_create_adhoc(null, jsonb_build_object(
  'title', 'Blumen giessen', 'points', 2, 'requires_verification', false, 'assigned_profile_id', pg_temp.id('emma'))) ->> 'id')::uuid;
insert into ids select 'reward', (api.reward_save(null, '{"title":"Glace","cost_points":2,"requires_approval":true}') ->> 'id')::uuid;
insert into tok select 'emma', api.shortcut_token_create(null, pg_temp.id('emma'), 'Emmas Phone') ->> 'token';
insert into tok select 'papa', api.assistant_key_create(null, null, 'Claude') ->> 'token';
select pg_temp.owner();
insert into ids select 'tisch', id from app.task_definition where household_id = pg_temp.id('hh_a') and title = 'Tisch decken';

select pg_temp.as_service();
select is((api.tasks_materialise(pg_temp.id('hh_a'), jsonb_build_array(jsonb_build_object(
  'definition_id', pg_temp.id('tisch'), 'due_on', pg_temp.today()))) ->> 'created')::int, 1,
  'on: the job materialises a chore');
select pg_temp.owner();
insert into ids select 'tisch_today', id from app.task_instance
 where definition_id = pg_temp.id('tisch') and due_on = pg_temp.today();

select pg_temp.as_emma();
select api.task_complete(null, pg_temp.id('adhoc_done'));
select api.task_complete(null, pg_temp.id('tisch_today'));
insert into ids select 'redemption', (api.reward_request(null, pg_temp.id('reward')) ->> 'id')::uuid;

select pg_temp.as_service();
select is((api.tasks_close_day(pg_temp.id('hh_a'), pg_temp.today() - 1) ->> 'badges_awarded')::int, 1,
  'on: the night closes the day and awards the first badge');

select pg_temp.as_papa();
insert into snap select 'on', pg_temp.seen();
select is((select count(*)::int from snap s, jsonb_each(s.v) e where s.name = 'on' and e.value = '0'::jsonb), 0,
  'on: the household reads chores, tasks, points, rewards, requests, streaks and badges');
select is(jsonb_array_length(api.board_week() -> 'open_tasks'), 1, 'on: the wall counts Emma''s open task');
insert into snap select 'review', api.week_review();
select is((select (v ->> 'chores_done')::int from snap where name = 'review'), 2, 'on: the weekly review counts the chores');
select pg_temp.as_service();
insert into snap select 'siri', api.shortcut_context(pg_temp.token('emma'), '{tasks}', null, 1);
select is((select jsonb_array_length(v -> 'tasks') from snap where name = 'siri'), 1, 'on: Siri knows Emma''s open chore');
select is((select (v ->> 'points')::int from snap where name = 'siri'), 4, 'on: and her points');
select ok(api.mcp_context(pg_temp.token('papa'), '{tasks_all,points}', null, 1) ?& array['tasks_all', 'balances'],
  'on: the assistant reads chores and points');
select pg_temp.owner();
insert into snap select 'kept', pg_temp.kept();

-- ---- a guardian switches Ämtli off -----------------------------------------------------------
select pg_temp.as_emma();
select throws_like($$ select api.set_setting(null, 'module.tasks', 'false') $$, '%guardian required%',
  'a child cannot switch Ämtli off');
select pg_temp.as_papa();
select lives_ok($$ select api.set_setting(null, 'module.tasks', 'false') $$, 'a guardian switches Ämtli off');

-- ---- off: reads -----------------------------------------------------------------------------
select is(pg_temp.seen(), '{"definitions":0,"instances":0,"ledger":0,"points":0,"rewards":0,"redemptions":0,"streaks":0,"badges":0,"awards":0}'::jsonb,
  'off: the household''s devices read nothing of Ämtli');
select is(api.board_week() -> 'open_tasks', '[]'::jsonb, 'off: the wall counts no open task');
select is((api.week_review() ->> 'chores_done')::int, 0, 'off: the weekly review counts no chore');
select is((select m -> 'highlight' ->> 'kind' from jsonb_array_elements(api.week_review() -> 'members') m
            where (m ->> 'profile_id')::uuid = pg_temp.id('emma')), 'here',
  'off: Emma''s highlight of the week is none of Ämtli''s (badge, streak, reward, chores)');
select is(jsonb_array_length(api.household_export_page(null, 'task_instance', null, 1000) -> 'rows'), 3,
  'off: the export still carries the tasks');

-- ---- off: writes ----------------------------------------------------------------------------
select throws_ok($$ select api.task_definition_save(null, '{"title":"Neu","assignment":"open"}') $$, 'P0001',
  'WW-MOD-001 module tasks is switched off', 'off: a chore cannot be saved');
select throws_ok(format($$ select api.task_definition_archive(null, %L) $$, pg_temp.id('tisch')), 'P0001',
  'WW-MOD-001 module tasks is switched off', 'off: a chore cannot be archived');
select throws_ok($$ select api.task_create_adhoc(null, '{"title":"Neu"}') $$, 'P0001',
  'WW-MOD-001 module tasks is switched off', 'off: a one-off task cannot be added');
select throws_ok(format($$ select api.task_skip(null, %L) $$, pg_temp.id('adhoc_open')), 'P0001',
  'WW-MOD-001 module tasks is switched off', 'off: a task cannot be skipped');
select throws_ok(format($$ select api.points_adjust(null, %L, 5, 'Bonus') $$, pg_temp.id('emma')), 'P0001',
  'WW-MOD-001 module tasks is switched off', 'off: points cannot be corrected');
select throws_ok($$ select api.reward_save(null, '{"title":"Kino","cost_points":9}') $$, 'P0001',
  'WW-MOD-001 module tasks is switched off', 'off: a reward cannot be saved');
select throws_ok(format($$ select api.reward_decide(null, %L, false, null) $$, pg_temp.id('redemption')), 'P0001',
  'WW-MOD-001 module tasks is switched off', 'off: a request cannot be decided');
select is(api.tasks_seed_starter(null), '{"definitions":0,"rewards":0,"badges":0}'::jsonb,
  'off: the starter content adds nothing');
select pg_temp.as_emma();
select throws_ok(format($$ select api.task_complete(null, %L) $$, pg_temp.id('adhoc_open')), 'P0001',
  'WW-MOD-001 module tasks is switched off', 'off: a child cannot tick a task');
select throws_ok(format($$ select api.task_undo(null, %L) $$, pg_temp.id('adhoc_done')), 'P0001',
  'WW-MOD-001 module tasks is switched off', 'off: a tick cannot be taken back');
select throws_ok(format($$ select api.reward_request(null, %L) $$, pg_temp.id('reward')), 'P0001',
  'WW-MOD-001 module tasks is switched off', 'off: a reward cannot be asked for');

-- ---- off: the jobs, Siri and the assistants ---------------------------------------------------
select pg_temp.as_service();
select ok(not exists (select 1 from jsonb_array_elements(api.tasks_schedule_all()) s
                       where (s ->> 'household_id')::uuid = pg_temp.id('hh_a')),
  'off: the nightly job does not list the household');
select ok(exists (select 1 from jsonb_array_elements(api.tasks_schedule_all()) s
                   where (s ->> 'household_id')::uuid = pg_temp.id('hh_b')),
  'off in A: the nightly job still lists household B');
-- The night, as tasks-nightly runs it: every listed household is materialised and closed.
select lives_ok($$
  select api.tasks_materialise((s ->> 'household_id')::uuid,
                               jsonb_build_array(jsonb_build_object('definition_id', pg_temp.id('def_b'),
                                                                    'due_on', pg_temp.today())))
           created,
         api.tasks_close_day((s ->> 'household_id')::uuid, pg_temp.today() - 1)
    from jsonb_array_elements(api.tasks_schedule_all()) s $$,
  'off in A: the night runs through for every listed household');
select is(api.tasks_close_day(pg_temp.id('hh_a'), pg_temp.today() - 2) ->> 'module_off', 'true',
  'off: closing the household''s day does nothing');
select is((api.tasks_materialise(pg_temp.id('hh_a'), jsonb_build_array(jsonb_build_object(
  'definition_id', pg_temp.id('tisch'), 'due_on', pg_temp.today() + 1))) ->> 'created')::int, 0,
  'off: materialising the household''s chores creates nothing');
select ok(not (api.shortcut_context(pg_temp.token('emma'), '{tasks}', null, 1) ? 'tasks'),
  'off: Siri has no chores to tell');
select is((api.shortcut_context(pg_temp.token('emma'), '{tasks}', null, 1) ->> 'points')::int, 0,
  'off: and no points');
select ok(not (api.mcp_context(pg_temp.token('papa'), '{tasks_all,points}', null, 1) ?| array['tasks_all', 'balances', 'ledger', 'streaks']),
  'off: the assistant reads no chores and no points');

select pg_temp.owner();
select is((select status from app.task_instance where id = pg_temp.id('late_b')), 'expired',
  'off in A: household B''s day was closed');
select is((select count(*)::int from app.task_instance where definition_id = pg_temp.id('def_b')), 1,
  'off in A: household B''s chore was materialised');
select is(pg_temp.kept(), (select v from snap where name = 'kept'), 'off: every row of Ämtli is kept');
select throws_ok($$ insert into app.task_instance (household_id, title, points, kind, due_on, opens_on, closes_on)
                    values (pg_temp.id('hh_a'), 'Job', 1, 'duty', current_date, current_date, current_date) $$, 'P0001',
  'WW-MOD-001 module tasks is switched off', 'off: a job''s write for the household is refused too');

-- ---- off in A: household B goes on ------------------------------------------------------------
select pg_temp.as_bea();
select is((select count(*)::int from api.task_instances), 2, 'off in A: household B reads its tasks');
select lives_ok($$ select api.task_create_adhoc(null, '{"title":"B neu"}') $$, 'off in A: household B adds a task');

-- ---- on again ---------------------------------------------------------------------------------
select pg_temp.as_papa();
select lives_ok($$ select api.set_setting(null, 'module.tasks', 'true') $$, 'a guardian switches Ämtli on again');
select is(pg_temp.seen(), (select v from snap where name = 'on'), 'on again: everything is back');
select is(jsonb_array_length(api.board_week() -> 'open_tasks'), 1, 'on again: the wall counts the open task');
select pg_temp.as_emma();
select is((api.task_complete(null, pg_temp.id('adhoc_open')) ->> 'points_credited')::int, 2,
  'on again: Emma ticks her task');
select pg_temp.as_service();
select ok(exists (select 1 from jsonb_array_elements(api.tasks_schedule_all()) s
                   where (s ->> 'household_id')::uuid = pg_temp.id('hh_a')),
  'on again: the nightly job lists the household');

-- ---- a pause costs nothing (owner, 2026-11-30) -----------------------------------------------
-- Emma brushes her teeth every day: a chain of 5, no joker spent this month. The nightly job has
-- materialised the days ahead, so the tasks of the last three days and of today exist and are open.
select pg_temp.owner();
insert into app.task_definition (household_id, title, kind, points, rrule, starts_on, assignment, assignee_profile_ids)
  values (pg_temp.id('hh_a'), 'Zähne putzen', 'duty', 1, 'FREQ=DAILY', pg_temp.today() - 10, 'fixed',
          array[pg_temp.id('emma')]);
insert into ids select 'teeth', id from app.task_definition where title = 'Zähne putzen';
insert into app.streak (household_id, profile_id, definition_id, current_length, longest_length,
                        last_completed_on, jokers_used, jokers_month)
  values (pg_temp.id('hh_a'), pg_temp.id('emma'), pg_temp.id('teeth'), 5, 5, pg_temp.today() - 4, 0,
          date_trunc('month', pg_temp.today()::timestamp)::date);
insert into app.task_instance (household_id, definition_id, title, points, kind, due_on, opens_on, closes_on,
                               assigned_profile_id)
  select pg_temp.id('hh_a'), pg_temp.id('teeth'), 'Zähne putzen', 1, 'duty', pg_temp.today() - n,
         pg_temp.today() - n, pg_temp.today() - n, pg_temp.id('emma')
    from generate_series(0, 3) n;
create function pg_temp.teeth(p_days_ago int) returns text language sql stable as $$
  select status from app.task_instance
   where definition_id = pg_temp.id('teeth') and due_on = pg_temp.today() - p_days_ago
$$;
create function pg_temp.chain() returns text language sql stable as $$
  select current_length || '/' || jokers_used from app.streak
   where profile_id = pg_temp.id('emma') and definition_id = pg_temp.id('teeth')
$$;
insert into snap select 'emma_points', to_jsonb(app.tasks_balance(pg_temp.id('emma')));

-- Off and on again the same day: nothing is skipped.
select pg_temp.as_papa();
select api.set_setting(null, 'module.tasks', 'false');
select pg_temp.owner();
select is((select count(*)::int from app.tasks_pause where household_id = pg_temp.id('hh_a') and on_at is null), 1,
  'switching Ämtli off starts a pause');
select pg_temp.as_papa();
select api.set_setting(null, 'module.tasks', 'true');
select pg_temp.owner();
select is((select count(*)::int from app.tasks_pause where household_id = pg_temp.id('hh_a') and on_at is null), 0,
  'switching it on again ends the pause');
select is((select count(*)::int from app.task_instance where definition_id = pg_temp.id('teeth') and status = 'open'), 4,
  'off and on again the same day: no task is skipped');

-- Off for three days, with the nights in between.
select pg_temp.as_papa();
select api.set_setting(null, 'module.tasks', 'false');
select pg_temp.owner();
update app.tasks_pause set off_at = off_at - interval '3 days'
 where household_id = pg_temp.id('hh_a') and on_at is null;
select pg_temp.as_service();
select lives_ok($$ select api.tasks_close_day((s ->> 'household_id')::uuid, pg_temp.today() - 3)
                     from jsonb_array_elements(api.tasks_schedule_all()) s $$, 'paused: the first night runs');
select is(api.tasks_close_day(pg_temp.id('hh_a'), pg_temp.today() - 2) ->> 'module_off', 'true',
  'paused: a night closes nothing for the household');
select pg_temp.as_papa();
select api.set_setting(null, 'module.tasks', 'true');
select pg_temp.owner();
select is(array[pg_temp.teeth(3), pg_temp.teeth(2), pg_temp.teeth(1), pg_temp.teeth(0)],
  array['skipped', 'skipped', 'skipped', 'open'],
  'on again: the tasks of the paused days are skipped, today''s stays open');
select is(pg_temp.chain(), '5/0', 'on again: the chain and the jokers are as they were');
select is(to_jsonb(app.tasks_balance(pg_temp.id('emma'))), (select v from snap where name = 'emma_points'),
  'on again: the points are as they were');

select pg_temp.as_service();
select is((api.tasks_close_day(pg_temp.id('hh_a'), pg_temp.today() - 2) ->> 'expired')::int, 0,
  'the next night counts no missed task');
select pg_temp.owner();
select is(pg_temp.chain(), '5/0', 'and the chain and the jokers stay');

-- Missed after Ämtli is on again: counts as usual (here the month's joker).
select pg_temp.as_service();
select is((api.tasks_close_day(pg_temp.id('hh_a'), pg_temp.today()) ->> 'expired')::int, 1,
  'a task missed after Ämtli is on again expires');
select pg_temp.owner();
select is(pg_temp.teeth(0), 'expired', 'as a miss');
select is(pg_temp.chain(), '5/1', 'and spends the joker as any missed day');

-- ---- deleting a household with Ämtli off ------------------------------------------------------
select pg_temp.as_papa();
select api.set_setting(null, 'module.tasks', 'false');
select pg_temp.owner();
select lives_ok($$ delete from app.household where id = pg_temp.id('hh_a') $$,
  'a household with Ämtli off can be deleted');
select is((select count(*)::int from app.task_instance where household_id = pg_temp.id('hh_a'))
        + (select count(*)::int from app.point_transaction where household_id = pg_temp.id('hh_a')), 0,
  'and its tasks and points go with it');

select * from finish();
rollback;
