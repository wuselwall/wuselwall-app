-- The eight modules behind their switches, together (ADR-024, issue #333).
--
-- The module migrations 20261130110000–20261130117000 were written side by side, each copying
-- the newest definition of a function it had to change. Migrations run in timestamp order and
-- `create or replace function` keeps only the last body, so a function that two of them
-- redefine would silently lose the earlier one's change. Among those eight migrations and
-- 20261130100000_modules.sql, two functions have more than one definition:
--
--   * app.key_context (what a Siri or assistant key reads; called by api.shortcut_context and
--     api.mcp_context, which 20261130113000_module_school.sql wraps in app.school_context):
--       - 20261130110000_module_tasks.sql drops the parts 'tasks', 'tasks_all' and 'points'
--         while Ämtli is off and answers 0 points;
--       - 20261130112000_module_meals.sql empties the parts 'meals' and 'recipes' (and
--         'ingredients') while Essen is off;
--     meals ran last, so the tasks change was lost. Neither handled the shopping list:
--     'lists' and the part 'shopping' still showed the household's lists, items and categories
--     while it was off (the function reads as its owner, past the guard's read policy).
--     Defined here once, from 20261016120000_assistant_keys.sql, with all three: the tasks
--     change exactly as in 20261130110000, the meals change exactly as in 20261130112000, and
--     the shopping list in the meals pattern: 'lists', 'shopping_items' and
--     'shopping_categories' answer empty lists while module.shopping is off, so the shape of
--     the answer (and the Edge Functions' code that reads `lists`) stays as it is.
--     One more, for the rituals: the part 'calendar' reads api.events, which since
--     20261130115000_module_rituals.sql hides `countdown`, `tradition` and `tradition_meal` by
--     the caller's household (app.module_on(text), from the JWT). A key's call has no
--     household in its JWT, so the view showed them while the rituals were off; here they are
--     false and null for such a household, as a device of it reads them.
--   * api.week_review (the weekly look-back): redefined by 20261130110000 (tasks),
--     20261130112000 (meals) and 20261130115000_module_rituals.sql. The rituals definition runs
--     last and already carries both other changes (every chore, badge, streak and reward part
--     only while tasks is on; the wish, cooked and meals parts only while meals is on) plus its
--     own (null while rituals is off). Checked line by line against the other two; it is not
--     redefined here.
--
-- No other function, view or trigger is defined by more than one of these migrations
-- (api.events, api.event_save and api.meal_move only by rituals; api.shortcut_context,
-- api.mcp_context, api.getting_started and api.ics_feed only by school; app.notices_for only by
-- shopping; app.key_actor only by assistants).
--
-- api_version: unchanged. The answer of app.key_context keeps its keys; a part only comes back
-- empty (or, for Ämtli's parts, absent as in 20261130110000) while its module is off.
-- Portable: plain plpgsql, no superuser right.

-- ================================================================== the assistants' context

-- As in 20261016120000_assistant_keys.sql, with the changes of 20261130110000_module_tasks.sql
-- (Ämtli) and 20261130112000_module_meals.sql (Essen), the shopping list's parts empty while
-- module.shopping is off, and the events' ritual fields hidden while module.rituals is off.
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
  v_tasks    boolean := app.module_on(a.household_id, 'tasks');
  v_shopping boolean := app.module_on(a.household_id, 'shopping');
  v_meals    boolean := app.module_on(a.household_id, 'meals');
  v_rituals  boolean := app.module_on(a.household_id, 'rituals');
begin
  -- Ämtli off: no chores and no points in any answer (20261130110000_module_tasks.sql).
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
               where v.id in (select l.id from app.shopping_list l where l.household_id = a.household_id)
                 -- ADR-024: no list while the household's shopping list is switched off.
                 and v_shopping),
    'equipment_hint', coalesce((app.setting_value(a.household_id, 'school.equipment_hint') #>> '{}')::boolean, true));

  if 'calendar' = any(p_parts) then
    select coalesce(array_agg(e.id), '{}'::uuid[]) into v_events
      from app.event e
     where e.household_id = a.household_id and e.deleted_at is null
       and (e.rrule is not null or e.rdates is not null
            or (e.start_date <= v_to and e.end_date >= v_from)
            or (e.starts_at < v_instants_to and e.ends_at > v_instants_from));
    v_out := v_out || jsonb_build_object(
      -- api.events hides a countdown and a tradition by the caller's household
      -- (20261130115000_module_rituals.sql); a key has none, so the rituals' switch is applied
      -- here, in the same shape.
      'events', (select coalesce(jsonb_agg(to_jsonb(v) || case when v_rituals then '{}'::jsonb
                                   else jsonb_build_object('countdown', false, 'tradition', false,
                                                           'tradition_meal', null) end
                                   order by v.id), '[]'::jsonb)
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
                   and v_meals));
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
                            and not v.checked
                            -- ADR-024: nothing while the household's shopping list is switched off.
                            and v_shopping),
      'shopping_categories', (select coalesce(jsonb_agg(to_jsonb(v) order by v.list_id, v.sort_order, v.id), '[]'::jsonb)
                                from api.shopping_categories v
                               where v.id in (select c.id from app.shopping_category c
                                               where c.household_id = a.household_id)
                                 and v_shopping));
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
                     and v_meals),
      'ingredients', (select coalesce(jsonb_agg(to_jsonb(v) order by v.recipe_id, v.position), '[]'::jsonb)
                        from api.recipe_ingredients v
                       where v.recipe_id in (select r.id from app.recipe r where r.household_id = a.household_id)
                         and v_meals));
  end if;

  return v_out;
end $$;

revoke all on function app.key_context(app.actor_t, text[], date, int) from public, anon, authenticated;
