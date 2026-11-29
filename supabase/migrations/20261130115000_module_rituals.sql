-- Rituale behind its switch (ADR-024, issue #351): a family switches the table question, the
-- weekly review, Vorfreude, traditions and meal wishes off as a whole.
--
-- Guarded (app.module_guard, module 'rituals'): the three tables the rituals created and only
-- they write.
--   * app.table_question   the family's own table questions and the bundled ones it hides
--   * app.meal_wish        Wunschessen
--   * app.tradition_meal   a tradition's meal
-- While the module is off every write to them is refused with WW-MOD-001 (hint module_off) and
-- the household's devices read none of their rows; the data stays and is back when the module
-- is switched on again. The export (the service role) still carries them.
--
-- The guard lets an update or delete through that arrives from inside another trigger, and the
-- meal plan relies on it while the rituals are off: a recipe it deletes sets meal_wish.recipe_id
-- and tradition_meal.recipe_id to null, a meal it changes or deletes gives its wish back
-- (app.meal_wish_follow and the meal_plan_entry_id foreign key), and a household that goes takes
-- everything along.
--
-- Not guarded, on purpose:
--   * app.event.countdown and app.event.tradition: columns of the calendar (core). api.events shows
--     them as false while the module is off, so no reader (the app, the occurrences, board-week
--     and search functions, an older app) sees a countdown or a tradition; api.event_save ignores
--     the keys 'countdown', 'tradition' and 'tradition_meal' and keeps the stored values. A
--     tradition no longer forces importance 'key' while off. The event's picture (icon_key) is
--     the calendar's and stays.
--   * app.meal_plan_entry.wished_by_profile_id: a column of the meal plan. api.meal_move does not
--     carry a wish across a swap while the module is off (the wish goes back to its wisher, as
--     when a meal changes); that write would otherwise be refused and the swap with it.
--   * The birthdays (app.profile.birthday, app.birthday_entry), Wusel, the celebrations and the
--     ambience.* settings: core.
--   * app.event_template.countdown: a calendar template's flag; the app does not offer it while
--     the module is off.
--
-- api.week_review answers null while the module is off (an older app reads null as "nothing to
-- look back at"), and reads the chores, badges, streaks and rewards only while 'tasks' is on and
-- the meal plan only while 'meals' is on.
-- Vorfreude, the table question's moments and the traditions are computed by the app; there is
-- no job of this module.
--
-- Redefined (newest definition copied, only the module checks added):
--   api.events       from 20261115110000_trips.sql
--   api.event_save   from 20261114120000_event_reminder.sql
--   api.meal_move    from 20261024110000_lighter_day_rituals.sql
--   api.week_review  from 20261025110000_lighter_day_rituals_fixes.sql
--
-- api_version: unchanged. Same views, columns, signatures and grants. An older app on a server
-- where the module is off reads no wishes and no questions, no countdown or tradition flags and
-- no look-back, and its writes to the rituals fail with WW-MOD-001.
-- Portable: triggers, restrictive RLS policies and plain functions, no superuser right.

-- ================================================================== the guard

select app.module_guard('app.table_question', 'rituals');
select app.module_guard('app.meal_wish', 'rituals');
select app.module_guard('app.tradition_meal', 'rituals');

-- ================================================================== the calendar's ritual flags

-- As in 20261115110000_trips.sql; countdown and tradition read false while the module is off.
create or replace view api.events with (security_invoker = true) as
  select e.id, e.calendar_id, e.title, e.description, e.location, e.kind, e.presence_state,
         e.status, e.importance, e.is_all_day, e.starts_at, e.ends_at, e.start_date, e.end_date,
         e.timezone, e.rrule, e.rdates, e.exdates, e.uid, e.sequence, e.created_by_profile_id,
         e.created_at, e.updated_at,
         coalesce((select array_agg(a.profile_id order by p.sort_order, p.id)
                     from app.event_attendee a
                     join app.profile p on p.id = a.profile_id
                    where a.event_id = e.id), '{}') as attendee_ids,
         e.icon_key,
         e.countdown and (select app.module_on('rituals')) as countdown,
         e.tradition and (select app.module_on('rituals')) as tradition,
         (select jsonb_build_object('slot', m.slot, 'recipe_id', m.recipe_id, 'free_text', m.free_text,
                                    'title', coalesce(r.title, m.free_text))
            from app.tradition_meal m left join app.recipe r on r.id = m.recipe_id
           where m.event_id = e.id) as tradition_meal,
         e.reminder_minutes,
         e.trip_id
    from app.event e
   where e.deleted_at is null;

-- As in 20261114120000_event_reminder.sql; while the module is off the keys 'countdown',
-- 'tradition' and 'tradition_meal' are ignored (the stored values stay) and a stored tradition
-- no longer makes the event a key appointment.
create or replace function api.event_save(p_actor uuid, p_event jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  a           app.actor_t;
  v_event     jsonb := p_event;
  v_result    jsonb;
  v_id        uuid;
  v_icon      text;
  v_tradition boolean;
  v_presence  boolean;
  v_meal      jsonb;
  v_slot      text;
  v_recipe    uuid;
  v_free      text;
  v_minutes   numeric;
  v_reminder  int;
  -- Off: the ritual keys are ignored and the stored flags and meal kept (ADR-024).
  v_rituals   boolean := app.module_on('rituals');
begin
  if jsonb_typeof(p_event) is distinct from 'object' then
    raise exception 'WW-CAL-001 invalid event' using errcode = '22023', hint = 'event_invalid';
  end if;
  if (p_event ? 'countdown' and jsonb_typeof(p_event -> 'countdown') <> 'boolean')
     or (p_event ? 'tradition' and jsonb_typeof(p_event -> 'tradition') <> 'boolean')
     or (p_event ? 'icon_key' and jsonb_typeof(p_event -> 'icon_key') not in ('string', 'null'))
     or (p_event ? 'reminder_minutes'
         and jsonb_typeof(p_event -> 'reminder_minutes') not in ('number', 'null')) then
    raise exception 'WW-CAL-001 invalid event' using errcode = '22023', hint = 'event_invalid';
  end if;
  v_icon := nullif(p_event ->> 'icon_key', '');
  if v_icon is not null and v_icon !~ '^[a-z0-9_]{1,40}$' then
    raise exception 'WW-CAL-001 invalid event' using errcode = '22023', hint = 'event_invalid';
  end if;
  -- A presence entry (away, travelling, …) is no ritual: no countdown, tradition, icon or meal.
  -- The app sends the keys with their empty values ('', false), which are fine.
  v_presence := p_event ->> 'kind' = 'presence';
  if v_presence and (
       coalesce((p_event ->> 'countdown')::boolean, false)
       or coalesce((p_event ->> 'tradition')::boolean, false)
       or v_icon is not null
       or (p_event ? 'tradition_meal' and jsonb_typeof(p_event -> 'tradition_meal') <> 'null')) then
    raise exception 'WW-CAL-001 invalid event' using errcode = '22023', hint = 'event_invalid';
  end if;
  -- The reminder: whole minutes, at most four weeks. An all-day event counts in whole days, and
  -- a presence entry reminds nobody.
  if jsonb_typeof(p_event -> 'reminder_minutes') = 'number' then
    v_minutes := (p_event ->> 'reminder_minutes')::numeric;
    if v_minutes <> trunc(v_minutes) or v_minutes < 0 or v_minutes > 40320
       or v_presence
       or (p_event ->> 'is_all_day' = 'true' and (v_minutes < 1440 or v_minutes % 1440 <> 0)) then
      raise exception 'WW-CAL-001 invalid event' using errcode = '22023', hint = 'event_invalid';
    end if;
    v_reminder := v_minutes::int;
  end if;
  v_tradition := case when v_presence then false
                      when v_rituals then (p_event ->> 'tradition')::boolean end;
  -- A tradition stays on the board even when an older app, which does not send the flag,
  -- saves it with its own importance.
  if v_rituals and coalesce(v_tradition, (select e.tradition from app.event e
                                           where (p_event ->> 'id') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
                                             and e.id = (p_event ->> 'id')::uuid), false) then
    v_event := v_event || jsonb_build_object('importance', 'key');
  end if;

  v_result := app.event_save_core(p_actor, v_event);
  v_id := (v_result ->> 'id')::uuid;
  a := app.actor(p_actor);

  update app.event set
    icon_key  = case when v_presence then null
                     when p_event ? 'icon_key' then v_icon else icon_key end,
    countdown = case when v_presence then false
                     when v_rituals and p_event ? 'countdown' then (p_event ->> 'countdown')::boolean
                     else countdown end,
    tradition = coalesce(v_tradition, tradition),
    -- is_all_day is what the core just wrote. A stored reminder an older app left on an event
    -- it turned into an all-day one is cleared unless it is whole days.
    reminder_minutes = case
      when v_presence then null
      when p_event ? 'reminder_minutes' then v_reminder
      when is_all_day and (reminder_minutes < 1440 or reminder_minutes % 1440 <> 0) then null
      else reminder_minutes end
   where id = v_id;

  if v_rituals and (p_event ? 'tradition_meal' or v_tradition is false) then
    v_meal := case when v_tradition is false then null else p_event -> 'tradition_meal' end;
    if v_meal is null or jsonb_typeof(v_meal) = 'null' then
      delete from app.tradition_meal where event_id = v_id;
    else
      v_slot   := v_meal ->> 'slot';
      v_recipe := app.meal_uuid(v_meal ->> 'recipe_id');
      v_free   := nullif(btrim(coalesce(v_meal ->> 'free_text', '')), '');
      if jsonb_typeof(v_meal) <> 'object'
         or v_slot is null or v_slot not in ('breakfast', 'lunch', 'dinner', 'snack')
         or (v_recipe is null) = (v_free is null)
         or length(coalesce(v_free, '')) > 120
         or (v_recipe is not null and not exists (
               select 1 from app.recipe r where r.id = v_recipe and r.household_id = a.household_id))
         or not (select e.tradition from app.event e where e.id = v_id) then
        raise exception 'WW-CAL-001 invalid event' using errcode = '22023', hint = 'event_invalid';
      end if;
      insert into app.tradition_meal (event_id, household_id, slot, recipe_id, free_text)
      values (v_id, a.household_id, v_slot, v_recipe,
              coalesce(v_free, (select left(r.title, 120) from app.recipe r where r.id = v_recipe)))
      on conflict (event_id) do update set
        slot = excluded.slot, recipe_id = excluded.recipe_id, free_text = excluded.free_text;
    end if;
  end if;

  if p_event ?| array['icon_key', 'countdown', 'tradition', 'tradition_meal', 'reminder_minutes'] then
    perform app.audit(a, 'event', v_id, 'flags',
      (select jsonb_build_object('icon_key', e.icon_key, 'countdown', e.countdown,
                                 'tradition', e.tradition, 'reminder_minutes', e.reminder_minutes)
         from app.event e where e.id = v_id));
  end if;
  return v_result;
end $$;

revoke all on function api.event_save(uuid, jsonb) from public, anon;
grant execute on function api.event_save(uuid, jsonb) to authenticated;

-- ================================================================== the meal plan's wishes

-- As in 20261024110000_lighter_day_rituals.sql; a swap carries a wish only while the module is on.
create or replace function api.meal_move(p_actor uuid, p_from_date date, p_from_slot text,
                              p_to_date date, p_to_slot text)
returns void language plpgsql security definer set search_path = '' as $$
declare
  a        app.actor_t := app.actor(p_actor);
  v_src    app.meal_plan_entry;
  v_dst    app.meal_plan_entry;
  v_has_dst boolean;
  v_wishes uuid[];
begin
  if a.device_class = 'kiosk' then
    raise exception 'not allowed on a kiosk' using errcode = '42501', hint = 'kiosk_forbidden';
  end if;
  if p_from_date is null or p_to_date is null
     or p_from_slot not in ('breakfast', 'lunch', 'dinner', 'snack')
     or p_to_slot not in ('breakfast', 'lunch', 'dinner', 'snack') then
    raise exception 'WW-MEAL-001 meal invalid' using errcode = '22023', hint = 'meal_invalid';
  end if;

  select * into v_src from app.meal_plan_entry
   where household_id = a.household_id and on_date = p_from_date and slot = p_from_slot
   for update;
  if not found then
    raise exception 'meal not found' using errcode = 'P0002', hint = 'meal_not_found';
  end if;
  if p_from_date = p_to_date and p_from_slot = p_to_slot then
    return;
  end if;

  select * into v_dst from app.meal_plan_entry
   where household_id = a.household_id and on_date = p_to_date and slot = p_to_slot
   for update;
  v_has_dst := found;
  if v_has_dst then
    -- With the rituals off the wish is not carried: app.meal_wish_follow gives it back.
    if app.module_on(a.household_id, 'rituals') then
      v_wishes := array(select w.id from app.meal_wish w where w.meal_plan_entry_id = v_dst.id);
    end if;
    delete from app.meal_plan_entry where id = v_dst.id;
  end if;

  update app.meal_plan_entry set on_date = p_to_date, slot = p_to_slot where id = v_src.id;
  if v_has_dst then
    insert into app.meal_plan_entry (id, household_id, on_date, slot, recipe_id, free_text, servings,
                                     cook_profile_id, at_time, guests, eating_overrides,
                                     shopping_generated_at, wished_by_profile_id)
    values (v_dst.id, v_dst.household_id, p_from_date, p_from_slot, v_dst.recipe_id, v_dst.free_text,
            v_dst.servings, v_dst.cook_profile_id, v_dst.at_time, v_dst.guests, v_dst.eating_overrides,
            v_dst.shopping_generated_at, v_dst.wished_by_profile_id);
    update app.meal_wish set status = 'planned', meal_plan_entry_id = v_dst.id
     where id = any (v_wishes);
  end if;

  perform app.audit(a, 'meal_plan_entry', v_src.id, 'move',
                    jsonb_build_object('from', jsonb_build_array(p_from_date, p_from_slot),
                                       'to', jsonb_build_array(p_to_date, p_to_slot),
                                       'swapped', v_has_dst));
  perform app.broadcast(a.household_id, 'meals');
end $$;

-- ================================================================== Wochenrückblick

-- As in 20261025110000_lighter_day_rituals_fixes.sql; null while the module is off, and the
-- chores and the meal plan only while their modules are on.
create or replace function api.week_review(p_week_start date default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  v_household uuid := app.jwt_household();
  v_tz        text;
  v_today     date;
  v_from      date;
  v_to        date;
  v_tasks     boolean;
  v_meals     boolean;
begin
  if v_household is null or not app.device_ok() then
    raise exception 'not allowed' using errcode = '42501', hint = 'not_allowed';
  end if;
  -- Off: no look-back, and no error for an older app that asks for it on a Sunday.
  if not app.module_on(v_household, 'rituals') then
    return null;
  end if;
  -- It reads the chores and the meal plan only while their modules are on.
  v_tasks := app.module_on(v_household, 'tasks');
  v_meals := app.module_on(v_household, 'meals');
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
                     where v_meals and e.household_id = v_household and e.wished_by_profile_id = p.id
                       and e.on_date between v_from and least(v_to, v_today)
                       and exists (select 1 from app.meal_wish w
                                    where w.meal_plan_entry_id = e.id and w.profile_id = p.id
                                      and w.status = 'planned')
                     order by e.on_date limit 1),
                   -- 5. every chore of a day done
                   (select jsonb_build_object('kind', 'all_done')
                      where v_tasks and exists (
                        select 1 from app.task_instance t
                         where t.household_id = v_household and t.assigned_profile_id = p.id
                           and t.due_on between v_from and v_to
                         group by t.due_on
                        having bool_and(t.status in ('done', 'verified')))),
                   -- 6. they cooked
                   (select jsonb_build_object('kind', 'cooked', 'title', coalesce(rc.title, e.free_text))
                      from app.meal_plan_entry e left join app.recipe rc on rc.id = e.recipe_id
                     where v_meals and e.household_id = v_household and e.cook_profile_id = p.id
                       and e.on_date between v_from and v_to
                     order by e.on_date desc limit 1),
                   -- 7. they helped
                   (select jsonb_build_object('kind', 'helped')
                      where v_tasks and exists (select 1 from app.task_instance t
                                     where t.household_id = v_household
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
       where v_meals and e.household_id = v_household and e.on_date between v_from and v_to
         and e.slot in ('lunch', 'dinner')), '[]'::jsonb));
end $$;

revoke all on function api.week_review(date) from public, anon;
grant execute on function api.week_review(date) to authenticated;
