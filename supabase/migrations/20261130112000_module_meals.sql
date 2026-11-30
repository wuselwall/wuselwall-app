-- The meal plan behind its switch (ADR-024, issue #345): a family that switches Essen off
-- (`module.meals`) keeps its recipes and its plan, but no device reads or writes them until
-- the module is on again.
--
-- Guarded, with app.module_guard (20261130100000_modules.sql), because the meal plan created
-- them and nothing else needs them while it is off:
--   * app.recipe, app.recipe_ingredient and app.meal_plan_entry (20261013180000_meals.sql).
--     Their api views (api.recipes, api.recipe_ingredients, api.meal_plan_entries,
--     api.meal_history) read as the device and come back empty; every write function
--     (recipe_save, recipe_delete, meal_set, meal_clear, meal_move, meal_eating_set) is
--     refused with WW-MOD-001 at the first row it writes. Cascades still pass while it is off:
--     deleting the household takes the rows along, and deleting a member or a shopping tile
--     clears the cook or the ingredient's tile (ON DELETE SET NULL).
--
-- Not guarded:
--   * app.meal_wish and app.tradition_meal belong to the rituals module (Wunschessen and the
--     traditions of specs/27), even though they point at a meal or a recipe.
--   * The columns other modules added to the meal plan's tables stay as they are
--     (meal_plan_entry.wished_by_profile_id of rituals); app.shopping_item's
--     source_meal_entry_ids and the shopping seam (api.meal_shopping_preview,
--     api.meal_shopping_generate, app.meal_shopping_rows) are the shopping module's
--     contract (#345) and change there.
--
-- Readers that act as the owner and would bypass the read policy skip the meal plan's part
-- for a household that switched it off:
--   * app.key_context, as in 20261016120000_assistant_keys.sql: the parts 'meals' and
--     'recipes' answer with empty lists, so Siri says "nothing planned" and the assistant
--     sees no recipe. The shape of the answer is unchanged.
--   * api.week_review, as in 20261025110000_lighter_day_rituals_fixes.sql: no "cooked" or
--     "their wish was on the table" highlight and an empty meals list.
-- The household export still carries the meal plan (ADR-024: off keeps the data). The
-- week board's Edge Function reads the entries with the caller's JWT and finds none.
--
-- api_version: unchanged. An older app that does not know the switch still shows the meal
-- tab; its reads come back empty and its writes fail with WW-MOD-001.
-- Portable: triggers and restrictive policies from app.module_guard, no superuser right.

select app.module_guard('app.recipe', 'meals');
select app.module_guard('app.recipe_ingredient', 'meals');
select app.module_guard('app.meal_plan_entry', 'meals');

-- ================================================================== the assistant's context

-- As in 20261016120000_assistant_keys.sql, except that the parts 'meals' and 'recipes' read
-- nothing while the household's meal plan is switched off.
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
begin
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
    'points', app.tasks_balance(a.profile_id),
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
                   and v.on_date between v_from and v_to
                   -- ADR-024: nothing while the household's meal plan is switched off.
                   and app.module_on(a.household_id, 'meals')));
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
                   where v.id in (select r.id from app.recipe r where r.household_id = a.household_id)
                     -- ADR-024: nothing while the household's meal plan is switched off.
                     and app.module_on(a.household_id, 'meals')),
      'ingredients', (select coalesce(jsonb_agg(to_jsonb(v) order by v.recipe_id, v.position), '[]'::jsonb)
                        from api.recipe_ingredients v
                       where v.recipe_id in (select r.id from app.recipe r where r.household_id = a.household_id)
                         and app.module_on(a.household_id, 'meals')));
  end if;

  return v_out;
end $$;

revoke all on function app.key_context(app.actor_t, text[], date, int) from public, anon, authenticated;

-- ================================================================== the week review

-- As in 20261025110000_lighter_day_rituals_fixes.sql, except that the meal plan's parts (the
-- highlights "their wish was on the table" and "they cooked", and the week's meals) are left
-- out while the household's meal plan is switched off.
create or replace function api.week_review(p_week_start date default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  v_household uuid := app.jwt_household();
  v_tz        text;
  v_today     date;
  v_from      date;
  v_to        date;
  v_meals     boolean;
begin
  if v_household is null or not app.device_ok() then
    raise exception 'not allowed' using errcode = '42501', hint = 'not_allowed';
  end if;
  select h.timezone into v_tz from app.household h where h.id = v_household;
  v_today := (now() at time zone coalesce(v_tz, 'UTC'))::date;
  v_from := coalesce(p_week_start, v_today - (extract(isodow from v_today)::int - 1));
  v_from := v_from - (extract(isodow from v_from)::int - 1);
  v_to := v_from + 6;
  v_meals := app.module_on(v_household, 'meals');

  return jsonb_build_object(
    'week_start', v_from,
    'chores_done', (select count(*) from app.task_instance t
                     where t.household_id = v_household and t.status in ('done', 'verified')
                       and t.due_on between v_from and v_to),
    'members', coalesce((
      select jsonb_agg(m.line order by m.sort_order, m.id)
        from (
          select p.id, p.sort_order,
                 jsonb_build_object('profile_id', p.id, 'highlight', coalesce(
                   -- 1. a badge earned
                   (select jsonb_build_object('kind', 'badge', 'title', d.title, 'icon_key', d.icon_key)
                      from app.badge_award b join app.badge_definition d on d.id = b.badge_definition_id
                     where b.profile_id = p.id
                       and (b.awarded_at at time zone coalesce(v_tz, 'UTC'))::date between v_from and v_to
                     order by b.awarded_at desc limit 1),
                   -- 2. a streak that reached a multiple of 7 this week: the chain grew by one for
                   --    each due day done this week, so it passed a multiple of 7 when its length
                   --    now is less than that many past one.
                   (select jsonb_build_object('kind', 'streak', 'title', td.title, 'icon_key', td.icon_key)
                      from app.streak s join app.task_definition td on td.id = s.definition_id
                     where s.profile_id = p.id and s.current_length >= 7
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
                     where x.profile_id = p.id and x.status in ('approved', 'fulfilled')
                       and (coalesce(x.decided_at, x.requested_at) at time zone coalesce(v_tz, 'UTC'))::date
                           between v_from and v_to
                     order by x.decided_at desc nulls last limit 1),
                   -- 4. their wish was on the table: a wish that was planned, on a day that has come
                   (select jsonb_build_object('kind', 'wish', 'title', coalesce(rc.title, e.free_text))
                      from app.meal_plan_entry e left join app.recipe rc on rc.id = e.recipe_id
                     where v_meals
                       and e.household_id = v_household and e.wished_by_profile_id = p.id
                       and e.on_date between v_from and least(v_to, v_today)
                       and exists (select 1 from app.meal_wish w
                                    where w.meal_plan_entry_id = e.id and w.profile_id = p.id
                                      and w.status = 'planned')
                     order by e.on_date limit 1),
                   -- 5. every chore of a day done
                   (select jsonb_build_object('kind', 'all_done')
                      where exists (
                        select 1 from app.task_instance t
                         where t.household_id = v_household and t.assigned_profile_id = p.id
                           and t.due_on between v_from and v_to
                         group by t.due_on
                        having bool_and(t.status in ('done', 'verified')))),
                   -- 6. they cooked
                   (select jsonb_build_object('kind', 'cooked', 'title', coalesce(rc.title, e.free_text))
                      from app.meal_plan_entry e left join app.recipe rc on rc.id = e.recipe_id
                     where v_meals
                       and e.household_id = v_household and e.cook_profile_id = p.id
                       and e.on_date between v_from and v_to
                     order by e.on_date desc limit 1),
                   -- 7. they helped
                   (select jsonb_build_object('kind', 'helped')
                      where exists (select 1 from app.task_instance t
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
       where v_meals
         and e.household_id = v_household and e.on_date between v_from and v_to
         and e.slot in ('lunch', 'dinner')), '[]'::jsonb));
end $$;

revoke all on function api.week_review(date) from public, anon;
grant execute on function api.week_review(date) to authenticated;
