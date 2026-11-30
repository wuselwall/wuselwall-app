-- Einkaufen behind its switch (ADR-024, issue #345): `module.shopping` off hides the lists, the
-- items, the catalogue, the trip notice and the learned words, and keeps every row.
--
--   * Guarded (app.module_guard): shopping_list, shopping_item, shopping_trip, shopping_category,
--     catalog_item, shopping_op, shopping_item_alias, shopping_run, match_correction. While the
--     module is off a write refuses with WW-MOD-001 (hint module_off) and the household's devices
--     read none of them: the api views come back empty, which an older app shows as an empty list.
--     Not guarded: app.match_word (the server's dictionary, no household in it) and the meal
--     plan's tables, including recipe_ingredient.catalog_item_id (a column of meals).
--   * The intake contract: app.shopping_intake(household, actor, items, source) is the one
--     function through which another module puts items on a list. Shopping chooses the list (the
--     default one), merges with an open item of the same name, takes the category from the name
--     (as every add does) and answers per item: added, merged or already (asked for once, and
--     open on the list already). app.shopping_intake_preview answers the same items without
--     writing: the name the list would show and whether it is open on the list already. Both
--     refuse with WW-MOD-001 while Einkaufen is off.
--   * app.shopping_item.source (jsonb): where an item came from, `[{"module": .., "ref": [..]}]`,
--     one entry per module. Backfilled from source_meal_entry_ids, which stays: the intake
--     still writes it for a meal's items, because the previous app release reads it.
--   * The meal plan's seam: api.meal_shopping_preview and api.meal_shopping_generate keep their
--     signatures and their answers, and with Einkaufen off they refuse with WW-MOD-001.
--     app.meal_shopping_rows and generate read and write no shopping table any more; they ask the
--     intake.
--   * Functions that would otherwise answer from or write to a guarded table for a household
--     with the module off: app.shopping_ensure_lists creates no list (a new family that chose
--     no shopping is created without one), app.shopping_target_list refuses with WW-MOD-001
--     (so a write says why instead of "list not found"), api.shopping_apply refuses the whole
--     batch with WW-MOD-001 (it used to return the open items, read as the owner), and
--     app.notices_for shows no trip in progress.
--   * Jobs: none of the server's jobs touches a shopping table. Deleting a household (the guard
--     lets its cascades through) and deactivating a member work while off.
--
-- api_version: unchanged. Additive: a column, internal functions, the guard. An older app
-- against a household with Einkaufen off reads empty lists and gets WW-MOD-001 for its writes;
-- its outbox drops each refused change with the message it shows for a refusal.
-- Portable: plain SQL, triggers and restrictive policies (20261130100000_modules.sql), no
-- superuser right.

-- ================================================================== where an item came from

alter table app.shopping_item add column source jsonb
  check (source is null or jsonb_typeof(source) = 'array');

update app.shopping_item
   set source = jsonb_build_array(jsonb_build_object('module', 'meals', 'ref', to_jsonb(source_meal_entry_ids)))
 where cardinality(source_meal_entry_ids) > 0;

-- [p_source] with [p_refs] added under [p_module]: the module's entry gains the references it
-- did not have yet, or the module gets an entry of its own.
create function app.shopping_source_add(p_source jsonb, p_module text, p_refs jsonb) returns jsonb
language plpgsql immutable set search_path = '' as $$
declare
  v_out   jsonb := '[]';
  v_entry jsonb;
  v_found boolean := false;
begin
  for v_entry in select value from jsonb_array_elements(coalesce(p_source, '[]')) loop
    if v_entry ->> 'module' = p_module then
      v_found := true;
      v_entry := jsonb_build_object('module', p_module, 'ref',
        (select coalesce(jsonb_agg(r order by o), '[]') from (
           select r, min(o) as o
             from jsonb_array_elements(coalesce(v_entry -> 'ref', '[]') || p_refs) with ordinality as x(r, o)
            group by r) d));
    end if;
    v_out := v_out || jsonb_build_array(v_entry);
  end loop;
  if not v_found then
    v_out := v_out || jsonb_build_array(jsonb_build_object('module', p_module, 'ref',
      (select coalesce(jsonb_agg(r order by o), '[]') from (
         select r, min(o) as o from jsonb_array_elements(p_refs) with ordinality as x(r, o) group by r) d)));
  end if;
  return v_out;
end $$;

-- ================================================================== the intake contract

-- Refuses while Einkaufen is off for p_household, with the code of every guarded write.
create function app.shopping_require_on(p_household uuid) returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if not app.module_on(p_household, 'shopping') then
    raise exception 'WW-MOD-001 module shopping is switched off'
      using errcode = 'P0001', hint = 'module_off';
  end if;
end $$;

-- What the intake would do with [p_items], without writing: per item {key, name, on_list}.
-- An item is {key, name, catalog_item_id?}; `name` comes back as the catalogue entry's name when
-- catalog_item_id names one of the household's entries, else as given; `on_list` is true when an
-- open, unticked item of that name is on the list the intake writes to (the default list).
create function app.shopping_intake_preview(p_household uuid, p_items jsonb) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_out jsonb;
begin
  perform app.shopping_require_on(p_household);
  if jsonb_typeof(p_items) is distinct from 'array' then
    raise exception 'WW-SHOP-001 intake invalid' using errcode = '22023', hint = 'intake_invalid';
  end if;

  select coalesce(jsonb_agg(jsonb_build_object('key', x.item ->> 'key', 'name', x.name,
           'on_list', exists (
             select 1 from app.shopping_item si
               join app.shopping_list sl on sl.id = si.list_id
              where sl.household_id = p_household and sl.is_default
                and si.trip_id is null and not si.checked
                and si.folded_name = app.fold(x.name)))
           order by x.pos), '[]'::jsonb)
    into v_out
    from (select i.item, i.pos,
                 coalesce((select c.name from app.catalog_item c
                            where c.household_id = p_household
                              and c.id::text = i.item ->> 'catalog_item_id'),
                          btrim(i.item ->> 'name')) as name
            from jsonb_array_elements(p_items) with ordinality as i(item, pos)) x;
  return v_out;
end $$;

-- Puts [p_items] on the household's default list for [p_actor] (who must be acting in this
-- request), on behalf of the module in [p_source] = {module, ref}. An item is
-- {key?, name, quantity?, ref?, once?}: `quantity` is the free text the item shows ("1250 g"),
-- `ref` what in the module the item comes from (else the source's ref), `once` asks for the item
-- to be on the list rather than for one more. Per item the answer is {key, item_id, status}:
-- 'added' (a new item), 'merged' (an open item of that name counts one more and keeps both
-- quantities, as any add does) or 'already' (`once`, and an open item of that name is there;
-- nothing changes). Answers {list_id, items}.
create function app.shopping_intake(p_household uuid, p_actor uuid, p_items jsonb, p_source jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  a         app.actor_t;
  v_module  text := nullif(btrim(coalesce(p_source ->> 'module', '')), '');
  v_list    uuid;
  v_item    jsonb;
  v_refs    jsonb;
  v_open    app.shopping_item;
  v_id      uuid;
  v_status  text;
  v_meals   uuid[];
  v_out     jsonb := '[]';
  v_changed boolean := false;
begin
  perform app.shopping_require_on(p_household);
  if v_module is null or jsonb_typeof(p_items) is distinct from 'array'
     or jsonb_array_length(p_items) > 200 then
    raise exception 'WW-SHOP-001 intake invalid' using errcode = '22023', hint = 'intake_invalid';
  end if;
  a := app.actor(p_actor);
  if a.household_id is distinct from p_household then
    raise exception 'unknown acting profile' using errcode = '42501', hint = 'actor_invalid';
  end if;

  v_list := app.shopping_target_list(p_household, null);
  for v_item in select value from jsonb_array_elements(p_items) loop
    v_refs := coalesce(v_item -> 'ref', p_source -> 'ref');
    v_refs := case
                when v_refs is null or jsonb_typeof(v_refs) = 'null' then '[]'::jsonb
                when jsonb_typeof(v_refs) = 'array' then v_refs
                else jsonb_build_array(v_refs) end;

    select * into v_open from app.shopping_item i
     where i.list_id = v_list and i.trip_id is null and not i.checked
       and i.folded_name = app.fold(btrim(coalesce(v_item ->> 'name', '')))
     limit 1 for update;
    if found and coalesce((v_item ->> 'once')::boolean, false) then
      v_id := v_open.id;
      v_status := 'already';
    else
      v_status := case when found then 'merged' else 'added' end;
      v_id := app.shopping_do_add(a, v_list, v_item ->> 'name', v_item ->> 'quantity');
      -- source_meal_entry_ids is read by the previous app release (the meals behind an item).
      if v_module = 'meals' then
        v_meals := array(select x::uuid from jsonb_array_elements_text(v_refs) x
                          where x ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$');
      end if;
      update app.shopping_item set
        source = app.shopping_source_add(source, v_module, v_refs),
        source_meal_entry_ids = case when v_module = 'meals' then array(
          select distinct x from unnest(coalesce(source_meal_entry_ids, '{}'::uuid[]) || v_meals) as x)
          else source_meal_entry_ids end
       where id = v_id;
      v_changed := true;
    end if;
    v_out := v_out || jsonb_build_array(jsonb_build_object(
      'key', v_item -> 'key', 'item_id', v_id, 'status', v_status));
  end loop;

  if v_changed then
    perform app.broadcast(p_household, 'shopping');
  end if;
  return jsonb_build_object('list_id', v_list, 'items', v_out);
end $$;

revoke execute on function app.shopping_source_add(jsonb, text, jsonb),
  app.shopping_require_on(uuid), app.shopping_intake_preview(uuid, jsonb),
  app.shopping_intake(uuid, uuid, jsonb, jsonb) from public, anon, authenticated;

-- ================================================================== the meal plan's seam

-- As in 20261013180000_meals.sql, but reading no shopping table: the name a catalogue-linked
-- line shows and whether a line is open on the list come from app.shopping_intake_preview.
create or replace function app.meal_shopping_rows(p_household uuid, p_from date, p_to date)
returns table (item_key text, item_name text, item_qty numeric, item_unit text,
               item_catalog_id uuid, item_entry_ids uuid[], item_on_list boolean)
language sql stable security definer set search_path = '' as $$
  with lines as (
    select e.id as entry_id, e.on_date, i.position,
           coalesce(i.catalog_item_id::text, 'n:' || lower(i.raw_name)) as k,
           i.catalog_item_id, i.unit, i.raw_name,
           i.quantity * (coalesce(e.servings, r.servings_default)::numeric / r.servings_default) as qty
      from app.meal_plan_entry e
      join app.recipe r on r.id = e.recipe_id
      join app.recipe_ingredient i on i.recipe_id = r.id
     where e.household_id = p_household
       and e.on_date between p_from and p_to
       and e.shopping_generated_at is null
  ),
  grouped as (
    select l.k, l.unit,
           max(l.catalog_item_id::text)::uuid as catalog_id,
           (array_agg(l.raw_name order by l.on_date, l.position))[1] as raw_shown,
           sum(l.qty) as qty,
           array_agg(distinct l.entry_id) as entry_ids
      from lines l
     group by l.k, l.unit
  ),
  rounded as (
    select g.k || '|' || coalesce(g.unit, '') as key, g.unit, g.catalog_id, g.raw_shown, g.entry_ids,
           case
             when g.qty is null then null
             when g.unit in ('g', 'ml', 'kg', 'l') then trim_scale(ceil(g.qty * 10) / 10)
             else ceil(g.qty)
           end as qty
      from grouped g
  ),
  asked as materialized (
    select app.shopping_intake_preview(p_household, coalesce(jsonb_agg(jsonb_build_object(
             'key', r.key, 'name', r.raw_shown, 'catalog_item_id', r.catalog_id)), '[]'::jsonb)) as answer
      from rounded r
  ),
  answers as (
    select x ->> 'key' as key, x ->> 'name' as name, (x ->> 'on_list')::boolean as on_list
      from asked, jsonb_array_elements(asked.answer) x
  )
  select r.key as item_key,
         coalesce(a.name, r.raw_shown) as item_name,
         r.qty as item_qty,
         r.unit as item_unit,
         r.catalog_id as item_catalog_id,
         r.entry_ids as item_entry_ids,
         coalesce(a.on_list, false) as item_on_list
    from rounded r
    left join answers a on a.key = r.key
   order by coalesce(a.name, r.raw_shown), r.unit
$$;

-- As in 20261013180000_meals.sql, plus: refuses with WW-MOD-001 while Einkaufen is off.
create or replace function api.meal_shopping_preview(p_actor uuid, p_from date, p_to date) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  a     app.actor_t := app.actor(p_actor);
  v_out jsonb;
begin
  perform app.require_module('shopping');
  if a.device_class = 'kiosk' then
    raise exception 'not allowed on a kiosk' using errcode = '42501', hint = 'kiosk_forbidden';
  end if;
  if p_from is null or p_to is null or p_to < p_from or p_to - p_from > 92 then
    raise exception 'WW-MEAL-001 meal invalid' using errcode = '22023', hint = 'meal_invalid';
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
           'key', r.item_key, 'name', r.item_name, 'quantity', r.item_qty, 'unit', r.item_unit,
           'catalog_item_id', r.item_catalog_id, 'meal_entry_ids', to_jsonb(r.item_entry_ids),
           'already_on_list', r.item_on_list)
         order by r.item_name, r.item_unit), '[]'::jsonb)
    into v_out
    from app.meal_shopping_rows(a.household_id, p_from, p_to) r;
  return v_out;
end $$;

-- As in 20261013180000_meals.sql, but the chosen lines go through app.shopping_intake instead of
-- being written here; the answer, the stamps, the audit row and the broadcasts are as before.
-- Refuses with WW-MOD-001 while Einkaufen is off.
create or replace function api.meal_shopping_generate(p_actor uuid, p_from date, p_to date, p_keys text[])
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  a        app.actor_t := app.actor(p_actor);
  v_items  jsonb;
  v_used   uuid[];
  v_answer jsonb;
  v_list   uuid;
  v_added  int;
begin
  perform app.require_module('shopping');
  if a.device_class = 'kiosk' then
    raise exception 'not allowed on a kiosk' using errcode = '42501', hint = 'kiosk_forbidden';
  end if;
  if p_from is null or p_to is null or p_to < p_from or p_to - p_from > 92 then
    raise exception 'WW-MEAL-001 meal invalid' using errcode = '22023', hint = 'meal_invalid';
  end if;

  -- Serialises two runs over the same meals: the second waits, then finds them stamped.
  perform 1 from app.meal_plan_entry
   where household_id = a.household_id and on_date between p_from and p_to
   for update;

  -- The chosen lines, each with its quantity as text ("1250 g") and the meals behind it.
  with chosen as materialized (
    select * from app.meal_shopping_rows(a.household_id, p_from, p_to) r
     where r.item_key = any(coalesce(p_keys, '{}'::text[]))
  )
  select (select coalesce(jsonb_agg(jsonb_build_object(
                    'key', c.item_key, 'name', c.item_name,
                    'quantity', nullif(left(concat_ws(' ',
                                  case when c.item_qty is not null then trim_scale(c.item_qty)::text end,
                                  c.item_unit), 40), ''),
                    'ref', to_jsonb(c.item_entry_ids))
                  order by c.item_name, c.item_unit), '[]'::jsonb)
            from chosen c),
         array(select distinct e from chosen c, unnest(c.item_entry_ids) as e)
    into v_items, v_used;

  v_answer := app.shopping_intake(a.household_id, a.profile_id, v_items,
                jsonb_build_object('module', 'meals',
                                   'ref', jsonb_build_object('from', p_from, 'to', p_to)));
  v_list := (v_answer ->> 'list_id')::uuid;
  select count(*)::int into v_added
    from jsonb_array_elements(v_answer -> 'items') x
   where x ->> 'status' in ('added', 'merged');

  if v_added > 0 then
    update app.meal_plan_entry set shopping_generated_at = now()
     where id = any(v_used) and household_id = a.household_id and shopping_generated_at is null;
    perform app.audit(a, 'shopping_list', v_list, 'meal_generate',
                      jsonb_build_object('added', v_added, 'from', p_from, 'to', p_to));
    perform app.broadcast(a.household_id, 'meals');
  end if;
  return jsonb_build_object('added', v_added);
end $$;

-- ================================================================== the shopping functions

-- As in 20261011160000_shopping_m11.sql, plus: a household with Einkaufen off gets no list (a
-- new family that chose no shopping is created without one; the switch on again creates it).
create or replace function app.shopping_ensure_lists(p_household uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_id uuid;
begin
  if not app.module_on(p_household, 'shopping') then
    return;
  end if;
  if exists (select 1 from app.shopping_list where household_id = p_household) then
    return;
  end if;
  insert into app.shopping_list (household_id, name, is_default, sort_order)
    values (p_household, 'Supermarkt', true, 0) returning id into v_id;
  perform app.shopping_seed_categories(v_id, p_household, 'supermarket');
end $$;

-- As in 20261011160000_shopping_m11.sql, plus: refuses with WW-MOD-001 while Einkaufen is off,
-- so every write that names a list says why.
create or replace function app.shopping_target_list(p_household uuid, p_list uuid) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid;
begin
  perform app.shopping_require_on(p_household);
  perform app.shopping_ensure_lists(p_household);
  if p_list is null then
    select id into v_id from app.shopping_list where household_id = p_household and is_default;
  else
    select id into v_id from app.shopping_list where household_id = p_household and id = p_list;
  end if;
  if v_id is null then
    raise exception 'list not found' using errcode = 'P0002', hint = 'list_not_found';
  end if;
  return v_id;
end $$;

-- As in 20261031120000_shopping_custom_match_auto_pins.sql, plus: refuses the whole batch with
-- WW-MOD-001 while Einkaufen is off. It writes the op log and answers with the open items, read
-- as the owner, so neither may happen then.
create or replace function api.shopping_apply(p_actor uuid, p_ops jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  a        app.actor_t := app.actor(p_actor);
  b        app.actor_t;
  v_op     jsonb;
  v_op_id  uuid;
  v_kind   text;
  v_status text;
  v_code   text;
  v_hint   text;
  v_out    jsonb := '[]';
begin
  perform app.shopping_require_on(a.household_id);
  if jsonb_typeof(p_ops) is distinct from 'array' or jsonb_array_length(p_ops) > 200 then
    raise exception 'invalid operations' using errcode = '22023', hint = 'ops_invalid';
  end if;

  -- Replays older than this are not expected; the log stays small.
  delete from app.shopping_op
   where household_id = a.household_id and applied_at < now() - interval '30 days';

  for v_op in select value from jsonb_array_elements(p_ops) loop
    begin
      v_op_id := (v_op ->> 'op_id')::uuid;
    exception when others then
      raise exception 'invalid operations' using errcode = '22023', hint = 'ops_invalid';
    end;
    if v_op_id is null then
      raise exception 'invalid operations' using errcode = '22023', hint = 'ops_invalid';
    end if;
    v_kind := coalesce(v_op ->> 'kind', '');

    if exists (select 1 from app.shopping_op where household_id = a.household_id and op_id = v_op_id) then
      v_out := v_out || jsonb_build_object('op_id', v_op_id, 'status', 'duplicate');
      continue;
    end if;

    v_code := null;
    begin
      b := case when v_op ? 'actor' then app.actor((v_op ->> 'actor')::uuid) else a end;
      v_status := app.shopping_apply_op(b, v_op);
    exception when others then
      get stacked diagnostics v_hint = pg_exception_hint;
      v_status := 'rejected';
      v_code := coalesce(nullif(v_hint, ''), sqlstate);
    end;

    insert into app.shopping_op (household_id, op_id, kind, status, code)
      values (a.household_id, v_op_id, left(v_kind, 20), v_status, v_code);
    v_out := v_out || jsonb_strip_nulls(
      jsonb_build_object('op_id', v_op_id, 'status', v_status, 'code', v_code));
  end loop;

  perform app.broadcast(a.household_id, 'shopping');
  return jsonb_build_object(
    'results', v_out,
    'items', (select coalesce(jsonb_agg(jsonb_build_object(
                'id', i.id, 'name', i.name, 'quantity', i.quantity, 'checked', i.checked,
                'added_by', i.added_by, 'checked_by', i.checked_by, 'checked_at', i.checked_at,
                'created_at', i.created_at, 'list_id', i.list_id, 'category_id', i.category_id,
                'count', i.count, 'catalog_item_id', i.catalog_item_id,
                'category_auto', i.category_auto)
                order by i.checked, i.created_at), '[]')
                from app.shopping_item i
               where i.household_id = a.household_id and i.trip_id is null));
end $$;

-- ================================================================== the trip notice

-- As in 20261114100000_shopping_start_notice.sql, plus: no trip in progress while Einkaufen is
-- off (the notice reads shopping_run and shopping_list as the owner).
create or replace function app.notices_for(a app.actor_t)
returns table (notice_key text, kind text, at timestamptz, name text, device_id uuid, profile_id uuid,
               data jsonb)
language plpgsql stable security definer set search_path = '' as $$
declare v_since timestamptz;
begin
  if a.device_class = 'kiosk' then
    return;
  end if;

  return query
  select 'join:' || l.id::text, 'join'::text, l.occurred_at, p.display_name, null::uuid, p.id, null::jsonb
    from app.audit_log l
    join app.profile p on p.id = l.actor_profile_id and p.household_id = a.household_id
   where app.guardian_ok(a)
     and l.household_id = a.household_id
     and l.entity_type = 'invitation' and l.action = 'accept'
     and l.occurred_at > now() - interval '14 days'
     and l.actor_profile_id <> a.profile_id
     and not exists (select 1 from app.notice_dismissal d
                      where d.profile_id = a.profile_id and d.notice_key = 'join:' || l.id::text);

  return query
  select k.key, k.kind, l.occurred_at, p.display_name, null::uuid, l.entity_id, null::jsonb
    from app.audit_log l
    join app.profile p on p.id = l.actor_profile_id and p.household_id = a.household_id
    cross join lateral (
      select case l.action when 'mfa_reset' then 'mfa_reset' else 'password_reset_issued' end as kind,
             case l.action when 'mfa_reset' then 'mfa_reset:' else 'password_reset_issued:' end || l.id::text as key) k
   where l.household_id = a.household_id
     and l.entity_type = 'profile' and l.action in ('mfa_reset', 'password_reset_code')
     and l.occurred_at > now() - interval '14 days'
     and l.actor_profile_id <> a.profile_id
     and (l.entity_id = a.profile_id or app.guardian_ok(a))
     and not exists (select 1 from app.notice_dismissal d
                      where d.profile_id = a.profile_id and d.notice_key = k.key);

  if (select p.kind from app.profile p where p.id = a.profile_id) = 'adult'
     and app.module_on(a.household_id, 'shopping')
     and app.setting_value(a.household_id, 'notify.shopping_start', a.profile_id)
           is distinct from 'false'::jsonb then
    return query
    select 'shopping:' || r.id::text, 'shopping'::text, r.started_at, p.display_name, null::uuid,
           r.profile_id, jsonb_build_object('list_id', r.list_id, 'list_name', sl.name)
      from app.shopping_run r
      join app.profile p on p.id = r.profile_id
      join app.shopping_list sl on sl.id = r.list_id
     where r.household_id = a.household_id
       and r.ended_at is null
       and r.started_at > now() - interval '2 hours'
       and r.profile_id <> a.profile_id
       and not exists (select 1 from app.notice_dismissal d
                        where d.profile_id = a.profile_id and d.notice_key = 'shopping:' || r.id::text);
  end if;

  if a.device_class = 'personal' then
    select created_at into v_since from app.device where id = a.device_id;
    return query
    select 'signin:' || d.id::text, 'signin'::text, d.created_at, d.label, d.id, null::uuid, null::jsonb
      from app.device d
     where d.household_id = a.household_id
       and d.profile_id = a.profile_id
       and d.class = 'personal'
       and d.revoked_at is null
       and d.id <> a.device_id
       and d.created_at > v_since
       and d.created_at > now() - interval '14 days'
       and not exists (select 1 from app.notice_dismissal x
                        where x.profile_id = a.profile_id and x.notice_key = 'signin:' || d.id::text);
  end if;
end $$;

-- ================================================================== the guard

select app.module_guard('app.shopping_list', 'shopping');
select app.module_guard('app.shopping_item', 'shopping');
select app.module_guard('app.shopping_trip', 'shopping');
select app.module_guard('app.shopping_category', 'shopping');
select app.module_guard('app.catalog_item', 'shopping');
select app.module_guard('app.shopping_op', 'shopping');
select app.module_guard('app.shopping_item_alias', 'shopping');
select app.module_guard('app.shopping_run', 'shopping');
select app.module_guard('app.match_correction', 'shopping');
