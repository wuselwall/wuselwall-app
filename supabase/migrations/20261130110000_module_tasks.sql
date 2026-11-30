-- Ämtli behind its switch (ADR-024, issue #344): the tasks module follows `module.tasks`.
--
-- While a household has switched Ämtli off:
--   * Its devices read no chore, task, point, reward, request, streak or badge, and every write to
--     them is refused with WW-MOD-001 (hint module_off): app.module_guard on the nine tables of
--     20261013170000_tasks.sql (task_definition, task_instance, point_transaction, reward,
--     reward_redemption, streak, badge_definition, badge_award, tasks_day_closed). Only the tasks
--     module writes them, and neither core nor another module needs them while Ämtli is off.
--     Nothing else is guarded: the tasks.* settings live in core's settings table, the new
--     app.tasks_pause (below) is written as Ämtli goes off, and the Ämtli columns of core's
--     tables (none today) would stay as they are.
--   * The nightly job leaves it alone. api.tasks_schedule_all lists only households with Ämtli on,
--     so tasks-nightly neither materialises nor closes a day there, and the guard's trigger is never
--     reached: one family's switch cannot make the job fail for the others. api.tasks_materialise
--     and api.tasks_close_day answer "nothing done" for such a household as well, for a caller that
--     raced the switch (tasks-materialise after a save, a job that read the schedule just before).
--   * The starter chores, rewards and badges are not added (app.tasks_seed_starter_for answers
--     zero), so a household created with Ämtli off is created without an error.
--   * Functions that read the tables with the owner's rights skip them: app.key_context (the
--     answers of Siri and the assistants, read with the service role) has no chores and 0 points,
--     and api.week_review (the rituals module's weekly review) counts no chores and shows no
--     badge, streak, reward or chore highlight. Both are copied from their newest migration with
--     only these lines changed.
-- What the devices read through the api views and api.board_week (security invoker) is empty by
-- the guard's policy and needs no change. The export reads with the owner's rights and still
-- carries everything: off keeps the data, and switching Ämtli on again brings it all back.
--
-- A pause costs nothing (owner's decision, 2026-11-30): days while Ämtli was off do not count.
-- app.tasks_pause records when a household switched it off and on again, written by a trigger on
-- the switch's row in app.household_setting, whoever writes it (api.set_setting, an operator).
-- When Ämtli comes back on, every task still open whose window ended on a paused day (from the
-- day it was switched off to the day before it came back) is marked 'skipped', the status a
-- guardian's skip already has: neither done nor missed, so no joker is spent and no streak breaks
-- (a streak counts completed due days; only a miss, an expired task, touches it), and the nightly
-- close never sees it. The rows stay, and so do points, rewards and streaks. A task whose window
-- still runs on the day Ämtli comes back on stays open and counts as usual; off and on again on
-- the same day therefore skips nothing. A task missed before the switch-off (its window ended the
-- day before) is still a miss.
--
-- api_version: unchanged. An older app that does not know the switch reads empty lists and its
-- writes fail with WW-MOD-001.
-- Portable: the triggers and restrictive policies of app.module_guard, one row trigger on
-- app.household_setting and plain functions; no superuser right.

-- ================================================================== the guard

select app.module_guard('app.task_definition', 'tasks');
select app.module_guard('app.task_instance', 'tasks');
select app.module_guard('app.point_transaction', 'tasks');
select app.module_guard('app.reward', 'tasks');
select app.module_guard('app.reward_redemption', 'tasks');
select app.module_guard('app.streak', 'tasks');
select app.module_guard('app.badge_definition', 'tasks');
select app.module_guard('app.badge_award', 'tasks');
select app.module_guard('app.tasks_day_closed', 'tasks');

-- ================================================================== a pause costs nothing

-- When a household had Ämtli off: one row per pause, on_at null while it lasts. Not guarded: it
-- is written as the module goes off. No device reads it; the export carries it.
create table app.tasks_pause (
  id           uuid primary key default gen_random_uuid(),
  household_id uuid not null references app.household on delete cascade,
  off_at       timestamptz not null default now(),
  on_at        timestamptz,
  check (on_at is null or on_at >= off_at)
);
create unique index tasks_pause_running on app.tasks_pause (household_id) where on_at is null;
alter table app.tasks_pause enable row level security;
alter table app.tasks_pause force row level security;
create policy owner_all on app.tasks_pause to postgres using (true) with check (true);
revoke all on app.tasks_pause from public, anon, authenticated, service_role;

insert into app.export_table (name, position, omit, keep) values ('tasks_pause', 365, '{}', null);

-- Follows the household's switch `module.tasks`: off opens a pause; on closes it and skips the
-- tasks whose window ended while Ämtli was off (see the top of this file).
create function app.tasks_pause_follow() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_row   app.household_setting := case when tg_op = 'DELETE' then old else new end;
  v_pause app.tasks_pause;
  v_tz    text;
  v_today date;
begin
  if v_row.key <> 'module.tasks' or v_row.profile_id is not null or v_row.device_id is not null then
    return null;
  end if;
  -- A household being deleted takes its settings along: nothing to follow.
  select h.timezone into v_tz from app.household h where h.id = v_row.household_id;
  if not found then
    return null;
  end if;
  select * into v_pause from app.tasks_pause p
   where p.household_id = v_row.household_id and p.on_at is null for update;

  if not app.module_on(v_row.household_id, 'tasks') then
    if v_pause.id is null then
      insert into app.tasks_pause (household_id) values (v_row.household_id);
    end if;
  elsif v_pause.id is not null then
    update app.tasks_pause set on_at = now() where id = v_pause.id;
    v_today := (now() at time zone v_tz)::date;
    update app.task_instance set status = 'skipped', updated_at = now()
     where household_id = v_row.household_id and status = 'open'
       and closes_on >= (v_pause.off_at at time zone v_tz)::date and closes_on < v_today;
    if found then
      perform app.broadcast(v_row.household_id, 'tasks');
    end if;
  end if;
  return null;
end $$;

create trigger tasks_pause_follow after insert or update or delete on app.household_setting
  for each row execute function app.tasks_pause_follow();

revoke all on function app.tasks_pause_follow() from public, anon, authenticated, service_role;

-- A household that has Ämtli off already is in a pause from now on.
insert into app.tasks_pause (household_id)
  select h.id from app.household h where not app.module_on(h.id, 'tasks');

-- ================================================================== the jobs

-- As in 20261015105000_jobs_skip_deleted.sql, without the households that switched Ämtli off.
create or replace function api.tasks_schedule_all() returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  if not app.is_service_role() then
    raise exception 'service role required' using errcode = '42501', hint = 'service_role_required';
  end if;
  return coalesce((select jsonb_agg(app.tasks_schedule_of(h.id) order by h.id)
                     from app.household h
                    where h.deleted_at is null and app.module_on(h.id, 'tasks')), '[]'::jsonb);
end $$;

-- As in 20261102110000_household_trust.sql; nothing is created where Ämtli is off.
create or replace function api.tasks_materialise(p_household uuid, p_due jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_today   date;
  v_created int;
begin
  if not app.is_service_role() then
    raise exception 'service role required' using errcode = '42501', hint = 'service_role_required';
  end if;
  if p_household is null or jsonb_typeof(p_due) is distinct from 'array' then
    raise exception 'WW-TSK-001 task invalid' using errcode = '22023', hint = 'task_invalid';
  end if;
  v_today := app.tasks_today(p_household);
  if v_today is null then
    raise exception 'WW-TSK-001 task invalid' using errcode = '22023', hint = 'task_invalid';
  end if;
  if not app.module_on(p_household, 'tasks') then
    return jsonb_build_object('created', 0);
  end if;

  v_created := app.tasks_materialise_rows(p_household, (
    select coalesce(jsonb_agg(x), '[]'::jsonb) from jsonb_array_elements(p_due) x
     where (x ->> 'due_on')::date <= v_today + 14));
  if v_created > 0 then
    perform app.broadcast(p_household, 'tasks');
  end if;
  return jsonb_build_object('created', v_created);
end $$;

-- As in 20261013170000_tasks.sql; a household with Ämtli off has no day to close.
create or replace function api.tasks_close_day(p_household uuid, p_day date) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  i         app.task_instance;
  v_closed  int;
  v_expired int := 0;
  v_badges  int;
begin
  if not app.is_service_role() then
    raise exception 'service role required' using errcode = '42501', hint = 'service_role_required';
  end if;
  if p_household is null or p_day is null then
    raise exception 'WW-TSK-001 task invalid' using errcode = '22023', hint = 'task_invalid';
  end if;
  if not app.module_on(p_household, 'tasks') then
    return jsonb_build_object('already_closed', false, 'expired', 0, 'badges_awarded', 0, 'module_off', true);
  end if;

  insert into app.tasks_day_closed (household_id, day) values (p_household, p_day)
  on conflict do nothing;
  get diagnostics v_closed = row_count;
  if v_closed = 0 then
    return jsonb_build_object('already_closed', true, 'expired', 0, 'badges_awarded', 0);
  end if;

  for i in select * from app.task_instance
            where household_id = p_household and status = 'open' and closes_on <= p_day
            order by due_on, id
            for update
  loop
    update app.task_instance set status = 'expired', updated_at = now() where id = i.id;
    v_expired := v_expired + 1;
    if i.assigned_profile_id is not null and i.definition_id is not null then
      perform app.tasks_streak_miss(p_household, i.assigned_profile_id, i.definition_id, i.due_on);
    end if;
  end loop;

  v_badges := app.tasks_evaluate_badges(p_household);
  if v_expired > 0 or v_badges > 0 then
    perform app.broadcast(p_household, 'tasks');
  end if;
  return jsonb_build_object('already_closed', false, 'expired', v_expired, 'badges_awarded', v_badges);
end $$;

-- ================================================================== the starter content

-- As in 20261015100000_households.sql; nothing is added where Ämtli is off.
create or replace function app.tasks_seed_starter_for(a app.actor_t) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_today   date := app.tasks_today(a.household_id);
  v_kids    uuid[];
  v_approve boolean := (app.setting_value(a.household_id, 'tasks.reward_approval_default') #>> '{}') = 'required';
  v_defs    int := 0;
  v_rewards int := 0;
  v_badges  int := 0;
begin
  if not app.module_on(a.household_id, 'tasks') then
    return jsonb_build_object('definitions', 0, 'rewards', 0, 'badges', 0);
  end if;
  select coalesce(array_agg(p.id order by p.sort_order, p.id), '{}'::uuid[]) into v_kids
    from app.profile p where p.household_id = a.household_id and p.active and p.kind = 'child';

  if cardinality(v_kids) >= 1 and not exists (select 1 from app.task_definition
       where household_id = a.household_id and title = 'Tisch decken') then
    insert into app.task_definition (household_id, title, kind, points, rrule, starts_on, assignment,
                                     assignee_profile_ids)
    values (a.household_id, 'Tisch decken', 'duty', 1, 'FREQ=DAILY', v_today, 'rotating', v_kids);
    v_defs := v_defs + 1;
  end if;
  if cardinality(v_kids) >= 1 and not exists (select 1 from app.task_definition
       where household_id = a.household_id and title = 'Spülmaschine ausräumen') then
    insert into app.task_definition (household_id, title, kind, points, rrule, starts_on, assignment,
                                     assignee_profile_ids)
    values (a.household_id, 'Spülmaschine ausräumen', 'duty', 1, 'FREQ=DAILY', v_today, 'rotating', v_kids);
    v_defs := v_defs + 1;
  end if;
  if cardinality(v_kids) >= 1 and not exists (select 1 from app.task_definition
       where household_id = a.household_id and title = 'Zimmer aufräumen') then
    insert into app.task_definition (household_id, title, kind, points, rrule, starts_on, assignment,
                                     assignee_profile_ids, requires_verification)
    values (a.household_id, 'Zimmer aufräumen', 'duty', 2, 'FREQ=WEEKLY;BYDAY=SA', v_today, 'each',
            v_kids, true);
    v_defs := v_defs + 1;
  end if;
  if not exists (select 1 from app.task_definition
       where household_id = a.household_id and title = 'Müll rausbringen') then
    insert into app.task_definition (household_id, title, kind, points, rrule, starts_on, assignment,
                                     assignee_profile_ids)
    values (a.household_id, 'Müll rausbringen', 'bonus', 5, 'FREQ=WEEKLY', v_today, 'open', v_kids);
    v_defs := v_defs + 1;
  end if;
  if not exists (select 1 from app.task_definition
       where household_id = a.household_id and title = 'Beim Kochen helfen') then
    insert into app.task_definition (household_id, title, kind, points, rrule, starts_on, assignment,
                                     assignee_profile_ids)
    values (a.household_id, 'Beim Kochen helfen', 'bonus', 8, 'FREQ=WEEKLY', v_today, 'open', v_kids);
    v_defs := v_defs + 1;
  end if;

  -- Rewards at 5, 15 and 50 points: the 1 : 3 : 10 ratio of specs/06.
  if not exists (select 1 from app.reward where household_id = a.household_id and title = 'Samstagsfilm aussuchen') then
    insert into app.reward (household_id, title, cost_points, requires_approval)
    values (a.household_id, 'Samstagsfilm aussuchen', 5, v_approve);
    v_rewards := v_rewards + 1;
  end if;
  if not exists (select 1 from app.reward where household_id = a.household_id and title = '15 Minuten länger aufbleiben') then
    insert into app.reward (household_id, title, cost_points, requires_approval)
    values (a.household_id, '15 Minuten länger aufbleiben', 15, v_approve);
    v_rewards := v_rewards + 1;
  end if;
  if not exists (select 1 from app.reward where household_id = a.household_id and title = 'Ausflug nach Wahl') then
    insert into app.reward (household_id, title, cost_points, requires_approval)
    values (a.household_id, 'Ausflug nach Wahl', 50, v_approve);
    v_rewards := v_rewards + 1;
  end if;

  insert into app.badge_definition (household_id, key, title, description, rule)
  values
    (a.household_id, 'erste_aufgabe', 'Erste Aufgabe', 'Die erste Aufgabe erledigt', '{"type":"first_task"}'),
    (a.household_id, 'sieben_tage', 'Sieben Tage am Stück', 'Sieben Fälligkeiten hintereinander erledigt', '{"type":"streak_reached","length":7}'),
    (a.household_id, 'fuenfundzwanzig', 'Fünfundzwanzig Aufgaben', 'Fünfundzwanzig Aufgaben erledigt', '{"type":"total_tasks","count":25}'),
    (a.household_id, 'hundert_punkte', 'Hundert Punkte', 'Hundert Punkte verdient', '{"type":"points_earned","amount":100}')
  on conflict (household_id, key) do nothing;
  get diagnostics v_badges = row_count;

  perform app.audit(a, 'household', a.household_id, 'tasks_seed_starter',
                    jsonb_build_object('definitions', v_defs, 'rewards', v_rewards, 'badges', v_badges));
  perform app.broadcast(a.household_id, 'tasks');
  return jsonb_build_object('definitions', v_defs, 'rewards', v_rewards, 'badges', v_badges);
end $$;

-- ================================================================== reads with the owner's rights

-- As in 20261016120000_assistant_keys.sql; where Ämtli is off, no chores, no points.
create or replace function app.key_context(a app.actor_t, p_parts text[], p_from date, p_days int)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  h         app.household;
  v_today   date;
  v_from    date;
  v_to      date;
  v_region  text;
  v_out     jsonb;
  v_terms   uuid[];
  v_tts     uuid[];
  v_events  uuid[];
  v_members uuid[];
  v_instants_from timestamptz;
  v_instants_to   timestamptz;
  v_tasks   boolean := app.module_on(a.household_id, 'tasks');
begin
  -- Ämtli off: no chores and no points in any answer.
  if not v_tasks then
    p_parts := array(select x from unnest(p_parts) x where x not in ('tasks', 'tasks_all', 'points'));
  end if;
  select * into h from app.household where id = a.household_id;
  v_today := (now() at time zone h.timezone)::date;
  v_from := coalesce(p_from, v_today);
  if p_days is null or p_days not between 1 and 62 or v_from not between v_today - 7 and v_today + 400 then
    raise exception 'window invalid' using errcode = '22023', hint = 'window_invalid';
  end if;
  v_to := v_from + p_days - 1;
  -- Instants are widened by a day on each side, as calendar_data.ts does; expansion clips.
  v_instants_from := (v_from - 1)::timestamp at time zone 'UTC';
  v_instants_to := (v_to + 2)::timestamp at time zone 'UTC';
  v_region := nullif(app.setting_value(a.household_id, 'household.region') #>> '{}', '');
  select coalesce(array_agg(p.id), '{}'::uuid[]) into v_members
    from app.profile p where p.household_id = a.household_id;

  v_out := jsonb_build_object(
    'holder', (select jsonb_build_object('profile_id', p.id, 'display_name', p.display_name,
                                         'role', p.role, 'kind', p.kind)
                 from app.profile p where p.id = a.profile_id),
    'household', jsonb_build_object('name', h.name, 'timezone', h.timezone, 'locale', h.locale,
                                    'today', v_today, 'region', v_region),
    'window', jsonb_build_object('from', v_from, 'to', v_to),
    'members', (select coalesce(jsonb_agg(jsonb_build_object(
                  'id', p.id, 'display_name', p.display_name, 'role', p.role, 'kind', p.kind,
                  'default_presence_state', p.default_presence_state,
                  'default_presence_label', p.default_presence_label)
                  order by p.sort_order, p.created_at, p.id), '[]'::jsonb)
                  from app.profile p where p.household_id = a.household_id and p.active),
    'points', case when v_tasks then app.tasks_balance(a.profile_id) else 0 end,
    'lists', (select coalesce(jsonb_agg(to_jsonb(v) order by v.sort_order, v.id), '[]'::jsonb)
                from api.shopping_lists v
               where v.id in (select l.id from app.shopping_list l where l.household_id = a.household_id)),
    'equipment_hint', coalesce((app.setting_value(a.household_id, 'school.equipment_hint') #>> '{}')::boolean, true));

  if 'calendar' = any(p_parts) then
    select coalesce(array_agg(e.id), '{}'::uuid[]) into v_events
      from app.event e
     where e.household_id = a.household_id and e.deleted_at is null
       and (e.rrule is not null or e.rdates is not null
            or (e.start_date <= v_to and e.end_date >= v_from)
            or (e.starts_at < v_instants_to and e.ends_at > v_instants_from));
    v_out := v_out || jsonb_build_object(
      'events', (select coalesce(jsonb_agg(to_jsonb(v) order by v.id), '[]'::jsonb)
                   from api.events v where v.id = any(v_events)),
      'overrides', (select coalesce(jsonb_agg(to_jsonb(v) order by v.id), '[]'::jsonb)
                      from api.event_overrides v where v.event_id = any(v_events)),
      'external', (select coalesce(jsonb_agg(to_jsonb(v) order by v.id), '[]'::jsonb)
                     from api.external_occurrences v
                    where v.id in (select o.id from app.external_occurrence o
                                    where o.household_id = a.household_id)
                      and ((v.starts_at < v_instants_to and v.ends_at > v_instants_from)
                           or (v.start_date <= v_to and v.end_date >= v_from))),
      'busy_until', (select coalesce(jsonb_agg(to_jsonb(v) order by v.profile_id, v.on_date), '[]'::jsonb)
                       from api.busy_until v
                      where v.profile_id = any(v_members) and v.on_date between v_from and v_to));
  end if;

  if 'school' = any(p_parts) then
    select coalesce(array_agg(te.id), '{}'::uuid[]) into v_terms
      from app.school_term te
     where te.household_id = a.household_id and te.starts_on <= v_to and te.ends_on >= v_from;
    select coalesce(array_agg(tt.id), '{}'::uuid[]) into v_tts
      from app.timetable tt
     where tt.household_id = a.household_id and tt.term_id = any(v_terms)
       and tt.valid_from <= v_to and (tt.valid_to is null or tt.valid_to >= v_from);
    v_out := v_out || jsonb_build_object('school', jsonb_build_object(
      'schools', (select coalesce(jsonb_agg(to_jsonb(v) order by v.id), '[]'::jsonb)
                    from api.schools v
                   where v.id in (select s.id from app.school s where s.household_id = a.household_id)),
      'periods', (select coalesce(jsonb_agg(to_jsonb(v) order by v.id), '[]'::jsonb)
                    from api.school_periods v
                   where v.id in (select s.id from app.school_period s where s.household_id = a.household_id)),
      'terms', (select coalesce(jsonb_agg(to_jsonb(v) order by v.id), '[]'::jsonb)
                  from api.school_terms v where v.id = any(v_terms)),
      'subjects', (select coalesce(jsonb_agg(to_jsonb(v) order by v.id), '[]'::jsonb)
                     from api.subjects v
                    where v.id in (select s.id from app.subject s where s.household_id = a.household_id)),
      'timetables', (select coalesce(jsonb_agg(to_jsonb(v) order by v.id), '[]'::jsonb)
                       from api.timetables v where v.id = any(v_tts)),
      'lessons', (select coalesce(jsonb_agg(to_jsonb(v) order by v.id), '[]'::jsonb)
                    from api.timetable_lessons v where v.timetable_id = any(v_tts)),
      'exceptions', (select coalesce(jsonb_agg(to_jsonb(v) order by v.id), '[]'::jsonb)
                       from api.timetable_exceptions v
                      where v.timetable_id = any(v_tts) and v.on_date between v_from and v_to),
      'holidays', (select coalesce(jsonb_agg(to_jsonb(v) order by v.id), '[]'::jsonb)
                     from api.school_holidays v
                    where v.id in (select s.id from app.school_holiday s where s.household_id = a.household_id)
                      and v.starts_on <= v_to and v.ends_on >= v_from),
      -- The public holiday cache is not household data; only the countries in use are read.
      'public_feed', (select coalesce(jsonb_agg(to_jsonb(v) order by v.id), '[]'::jsonb)
                        from api.holiday_feed v
                       where v.kind = 'public' and v.starts_on <= v_to and v.ends_on >= v_from
                         and v.country in (
                           select split_part(r.code, '-', 1)
                             from (select s.region_code as code from app.school s
                                    where s.household_id = a.household_id
                                   union select v_region) r
                            where r.code is not null))));
  end if;

  if 'meals' = any(p_parts) then
    v_out := v_out || jsonb_build_object(
      'meals', (select coalesce(jsonb_agg(to_jsonb(v) order by v.on_date, v.slot), '[]'::jsonb)
                  from api.meal_plan_entries v
                 where v.id in (select m.id from app.meal_plan_entry m where m.household_id = a.household_id)
                   and v.on_date between v_from and v_to));
  end if;

  if 'tasks' = any(p_parts) then
    v_out := v_out || jsonb_build_object(
      'tasks', (select coalesce(jsonb_agg(to_jsonb(v) order by v.due_on, v.title, v.id), '[]'::jsonb)
                  from api.task_instances v
                 where v.id in (select i.id from app.task_instance i where i.household_id = a.household_id)
                   and v.status = 'open' and v.opens_on <= v_to and v.closes_on >= v_from
                   and (v.assigned_profile_id = a.profile_id or v.assigned_profile_id is null)));
  end if;

  if 'tasks_all' = any(p_parts) then
    v_out := v_out || jsonb_build_object(
      'tasks_all', (select coalesce(jsonb_agg(to_jsonb(v) order by v.due_on, v.title, v.id), '[]'::jsonb)
                      from api.task_instances v
                     where v.id in (select i.id from app.task_instance i where i.household_id = a.household_id)
                       and v.opens_on <= v_to and v.closes_on >= v_from));
  end if;

  if 'shopping' = any(p_parts) then
    v_out := v_out || jsonb_build_object(
      'shopping_items', (select coalesce(jsonb_agg(to_jsonb(v) order by v.list_id, v.created_at, v.id), '[]'::jsonb)
                           from api.shopping_items v
                          where v.id in (select i.id from app.shopping_item i where i.household_id = a.household_id)
                            and not v.checked),
      'shopping_categories', (select coalesce(jsonb_agg(to_jsonb(v) order by v.list_id, v.sort_order, v.id), '[]'::jsonb)
                                from api.shopping_categories v
                               where v.id in (select c.id from app.shopping_category c
                                               where c.household_id = a.household_id)));
  end if;

  if 'points' = any(p_parts) then
    v_out := v_out || jsonb_build_object(
      'balances', (select coalesce(jsonb_agg(to_jsonb(v) order by v.profile_id), '[]'::jsonb)
                     from api.point_balances v where v.profile_id = any(v_members)),
      'ledger', (select coalesce(jsonb_agg(to_jsonb(v) order by v.occurred_at desc, v.id), '[]'::jsonb)
                   from api.point_transactions v
                  where v.profile_id = any(v_members) and v.occurred_at >= now() - interval '30 days'),
      'streaks', (select coalesce(jsonb_agg(to_jsonb(v) || jsonb_build_object('title', d.title)
                                            order by v.profile_id, v.id), '[]'::jsonb)
                    from api.streaks v
                    left join app.task_definition d on d.id = v.definition_id
                   where v.profile_id = any(v_members)));
  end if;

  if 'recipes' = any(p_parts) then
    v_out := v_out || jsonb_build_object(
      'recipes', (select coalesce(jsonb_agg(to_jsonb(v) order by v.title, v.id), '[]'::jsonb)
                    from api.recipes v
                   where v.id in (select r.id from app.recipe r where r.household_id = a.household_id)),
      'ingredients', (select coalesce(jsonb_agg(to_jsonb(v) order by v.recipe_id, v.position), '[]'::jsonb)
                        from api.recipe_ingredients v
                       where v.recipe_id in (select r.id from app.recipe r where r.household_id = a.household_id)));
  end if;

  return v_out;
end $$;

-- As in 20261025110000_lighter_day_rituals_fixes.sql; where Ämtli is off, nothing of it.
create or replace function api.week_review(p_week_start date default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  v_household uuid := app.jwt_household();
  v_tz        text;
  v_today     date;
  v_from      date;
  v_to        date;
  v_tasks     boolean;
begin
  if v_household is null or not app.device_ok() then
    raise exception 'not allowed' using errcode = '42501', hint = 'not_allowed';
  end if;
  v_tasks := app.module_on(v_household, 'tasks');
  select h.timezone into v_tz from app.household h where h.id = v_household;
  v_today := (now() at time zone coalesce(v_tz, 'UTC'))::date;
  v_from := coalesce(p_week_start, v_today - (extract(isodow from v_today)::int - 1));
  v_from := v_from - (extract(isodow from v_from)::int - 1);
  v_to := v_from + 6;

  return jsonb_build_object(
    'week_start', v_from,
    'chores_done', (select count(*) from app.task_instance t
                     where v_tasks and t.household_id = v_household and t.status in ('done', 'verified')
                       and t.due_on between v_from and v_to),
    'members', coalesce((
      select jsonb_agg(m.line order by m.sort_order, m.id)
        from (
          select p.id, p.sort_order,
                 jsonb_build_object('profile_id', p.id, 'highlight', coalesce(
                   -- 1. a badge earned
                   (select jsonb_build_object('kind', 'badge', 'title', d.title, 'icon_key', d.icon_key)
                      from app.badge_award b join app.badge_definition d on d.id = b.badge_definition_id
                     where v_tasks and b.profile_id = p.id
                       and (b.awarded_at at time zone coalesce(v_tz, 'UTC'))::date between v_from and v_to
                     order by b.awarded_at desc limit 1),
                   -- 2. a streak that reached a multiple of 7 this week: the chain grew by one for
                   --    each due day done this week, so it passed a multiple of 7 when its length
                   --    now is less than that many past one.
                   (select jsonb_build_object('kind', 'streak', 'title', td.title, 'icon_key', td.icon_key)
                      from app.streak s join app.task_definition td on td.id = s.definition_id
                     where v_tasks and s.profile_id = p.id and s.current_length >= 7
                       and s.last_completed_on between v_from and v_to
                       and s.current_length % 7 < (
                         select count(*) from app.task_instance t
                          where t.household_id = v_household and t.assigned_profile_id = p.id
                            and t.definition_id = s.definition_id
                            and t.status in ('done', 'verified')
                            and t.due_on between v_from and s.last_completed_on)
                     order by s.current_length desc limit 1),
                   -- 3. a reward redeemed
                   (select jsonb_build_object('kind', 'reward', 'title', r.title, 'icon_key', r.icon_key)
                      from app.reward_redemption x join app.reward r on r.id = x.reward_id
                     where v_tasks and x.profile_id = p.id and x.status in ('approved', 'fulfilled')
                       and (coalesce(x.decided_at, x.requested_at) at time zone coalesce(v_tz, 'UTC'))::date
                           between v_from and v_to
                     order by x.decided_at desc nulls last limit 1),
                   -- 4. their wish was on the table: a wish that was planned, on a day that has come
                   (select jsonb_build_object('kind', 'wish', 'title', coalesce(rc.title, e.free_text))
                      from app.meal_plan_entry e left join app.recipe rc on rc.id = e.recipe_id
                     where e.household_id = v_household and e.wished_by_profile_id = p.id
                       and e.on_date between v_from and least(v_to, v_today)
                       and exists (select 1 from app.meal_wish w
                                    where w.meal_plan_entry_id = e.id and w.profile_id = p.id
                                      and w.status = 'planned')
                     order by e.on_date limit 1),
                   -- 5. every chore of a day done
                   (select jsonb_build_object('kind', 'all_done')
                      where exists (
                        select 1 from app.task_instance t
                         where v_tasks and t.household_id = v_household and t.assigned_profile_id = p.id
                           and t.due_on between v_from and v_to
                         group by t.due_on
                        having bool_and(t.status in ('done', 'verified')))),
                   -- 6. they cooked
                   (select jsonb_build_object('kind', 'cooked', 'title', coalesce(rc.title, e.free_text))
                      from app.meal_plan_entry e left join app.recipe rc on rc.id = e.recipe_id
                     where e.household_id = v_household and e.cook_profile_id = p.id
                       and e.on_date between v_from and v_to
                     order by e.on_date desc limit 1),
                   -- 7. they helped
                   (select jsonb_build_object('kind', 'helped')
                      where exists (select 1 from app.task_instance t
                                     where v_tasks and t.household_id = v_household
                                       and t.completed_by_profile_id = p.id
                                       and t.due_on between v_from and v_to)),
                   -- 8. always true, never a judgement
                   jsonb_build_object('kind', 'here'))) as line
            from app.profile p
           where p.household_id = v_household and p.active) m), '[]'::jsonb),
    'meals', coalesce((
      select jsonb_agg(jsonb_build_object(
               'on_date', e.on_date, 'slot', e.slot, 'title', coalesce(r.title, e.free_text),
               'wished_by_profile_id', e.wished_by_profile_id,
               'first_time', e.recipe_id is not null and not exists (
                 select 1 from app.meal_plan_entry o
                  where o.recipe_id = e.recipe_id and o.on_date < v_from))
             order by e.on_date, e.slot)
        from app.meal_plan_entry e left join app.recipe r on r.id = e.recipe_id
       where e.household_id = v_household and e.on_date between v_from and v_to
         and e.slot in ('lunch', 'dinner')), '[]'::jsonb));
end $$;
