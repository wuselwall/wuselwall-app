-- A meal wish from the wall (issue #407, specs/27 "Wunschessen").
--
-- api.meal_wish_set refused every wall device ("the wall takes no wishes"). A wish is the
-- member's own, like ticking a chore, and the wall is where the children are: the member chosen
-- on the wall now wishes there too. Everything else is as in 20261025130000: a profile must be
-- acting, meals.wishes decides who may wish, meals.wishes_per_week how many. Taking one's own
-- wish back (api.meal_wish_withdraw) never asked for the device; planning a wish
-- (api.meal_wish_plan) stays off the wall.
--
-- Same signature. The feature flag `wall-wishes` tells the app; against a server without it the
-- wall does not offer the wish.

create or replace function api.meal_wish_set(p_actor uuid, p_recipe_id uuid default null,
  p_free_text text default null, p_icon_key text default null, p_wish uuid default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  a        app.actor_t := app.actor(p_actor);
  v_who    text := app.household_setting_value(a.household_id, 'meals.wishes') #>> '{}';
  v_limit  int  := (app.household_setting_value(a.household_id, 'meals.wishes_per_week') #>> '{}')::int;
  v_free   text := nullif(btrim(coalesce(p_free_text, '')), '');
  v_icon   text := nullif(p_icon_key, '');
  v_kind   text;
  v_id     uuid;
begin
  if a.profile_id is null then
    raise exception 'WW-MEAL-010 wish invalid' using errcode = '22023', hint = 'wish_invalid';
  end if;
  -- One member's wishes are written one at a time, so the limit holds under double taps.
  select p.kind into v_kind from app.profile p where p.id = a.profile_id for update;
  if v_who = 'off' or (v_who = 'children' and v_kind is distinct from 'child') then
    raise exception 'WW-MEAL-012 wishes are off' using errcode = '42501', hint = 'wishes_off';
  end if;
  if (p_recipe_id is null) = (v_free is null)
     or length(coalesce(v_free, '')) > 60
     or (v_icon is not null and v_icon !~ '^[a-z0-9_]{1,40}$')
     or (p_recipe_id is not null and not exists (
           select 1 from app.recipe r where r.id = p_recipe_id and r.household_id = a.household_id)) then
    raise exception 'WW-MEAL-010 wish invalid' using errcode = '22023', hint = 'wish_invalid';
  end if;
  -- The recipe's title is kept as words too, so deleting the recipe leaves the wish.
  if p_recipe_id is not null then
    select left(r.title, 60) into v_free from app.recipe r where r.id = p_recipe_id;
  end if;

  if p_wish is not null then
    -- Only one's own open wish changes; a planned one has gone to the kitchen.
    select w.id into v_id from app.meal_wish w
     where w.id = p_wish and w.household_id = a.household_id
       and w.profile_id = a.profile_id and w.status = 'open';
    if v_id is null then
      raise exception 'wish not found' using errcode = 'P0002', hint = 'wish_not_found';
    end if;
  elsif (select count(*) from app.meal_wish w
          where w.profile_id = a.profile_id and w.status = 'open'
            and app.meal_wish_current(a.household_id, w.updated_at)) >= v_limit then
    select w.id into v_id from app.meal_wish w
     where w.profile_id = a.profile_id and w.status = 'open'
       and app.meal_wish_current(a.household_id, w.updated_at)
     order by w.created_at desc limit 1;
  end if;

  if v_id is not null then
    update app.meal_wish set recipe_id = p_recipe_id, free_text = v_free, icon_key = v_icon,
                             updated_at = now()
     where id = v_id;
    perform app.audit(a, 'meal_wish', v_id, 'update');
  else
    insert into app.meal_wish (household_id, profile_id, recipe_id, free_text, icon_key)
    values (a.household_id, a.profile_id, p_recipe_id, v_free, v_icon)
    returning id into v_id;
    perform app.audit(a, 'meal_wish', v_id, 'create');
  end if;
  perform app.broadcast(a.household_id, 'meals');
  return jsonb_build_object('id', v_id);
end $$;

revoke all on function api.meal_wish_set(uuid, uuid, text, text, uuid) from public, anon;
grant execute on function api.meal_wish_set(uuid, uuid, text, text, uuid) to authenticated;

create or replace function api.server_info()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'api_version', 2,
    'min_app_version', '1.0.0',
    'household_creation', case when app.household_creation_mode() = 'code' then 'token' else 'open' end,
    'claimed', app.server_claimed(),
    'features', jsonb_build_array(
      'calendar', 'ics', 'calendar-import', 'school', 'tasks', 'meals', 'shopping', 'holidays',
      'lighter-day', 'event-templates', 'password-reset', 'claim', 'local-matching', 'event-import',
      'shopping-start', 'event-reminder', 'services', 'trips', 'pack-items', 'birthday-list',
      'modules', 'household-holidays', 'pocket-money', 'adult-settings-pin', 'wall-wishes'
    )
  );
$$;
