-- Modules (ADR-024, issue #344): a family switches whole functions on and off.
--
-- This migration brings the machinery and switches nothing off:
--   * one household setting per module, `module.<id>`, on by default, changed by a guardian
--     through the ordinary settings functions (audit, export and Realtime come with them);
--   * app.module_on(household, module) and app.require_module(module) for functions and jobs;
--   * app.module_guard(table, module): a module's table refuses writes with WW-MOD-001 and
--     reads as empty for the household's devices while the module is off;
--   * app.module_table: which table belongs to which module.
--
-- Each module guards its own tables in a migration of its own. Until it does, its switch is in
-- the catalogue and the app hides the module, but the server still answers for it.
--
-- Off keeps the data: nothing here deletes, and the service role (the export, the jobs) still
-- reads everything. A job skips households whose module is off (app.module_on).
--
-- api_version: unchanged. Additive: an older app does not know the settings and shows every
-- module; once a table is guarded, its reads come back empty and its writes fail with
-- WW-MOD-001, which that app shows as a general failure.
-- Portable: plain triggers and restrictive RLS policies, no superuser right.

-- ================================================================== the switches

insert into app.setting_definition (key, scope, type, default_value, constraints, self_service, since_migration) values
  ('module.tasks',      'household', 'boolean', 'true', '{}', false, '20261130100000'),
  ('module.shopping',   'household', 'boolean', 'true', '{}', false, '20261130100000'),
  ('module.meals',      'household', 'boolean', 'true', '{}', false, '20261130100000'),
  ('module.school',     'household', 'boolean', 'true', '{}', false, '20261130100000'),
  ('module.trips',      'household', 'boolean', 'true', '{}', false, '20261130100000'),
  ('module.rituals',    'household', 'boolean', 'true', '{}', false, '20261130100000'),
  ('module.services',   'household', 'boolean', 'true', '{}', false, '20261130100000'),
  ('module.assistants', 'household', 'boolean', 'true', '{}', false, '20261130100000');

-- Whether p_module is on for p_household. A module without a switch (an older catalogue, a
-- misspelt id) and a call without a household count as on: the guard must never be the
-- reason something stops that no family switched off.
create function app.module_on(p_household uuid, p_module text) returns boolean
language sql stable security definer set search_path = '' as $$
  select p_household is null
      or coalesce(app.household_setting_value(p_household, 'module.' || p_module) <> 'false'::jsonb, true)
$$;

-- For the caller's household, as its JWT names it.
create function app.module_on(p_module text) returns boolean
language sql stable security definer set search_path = '' as $$
  select app.module_on(app.jwt_household(), p_module)
$$;

-- For a function that touches no guarded table but belongs to a module (an Edge Function's
-- RPC, a read that composes): refuses while the module is off.
create function app.require_module(p_module text) returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if not app.module_on(p_module) then
    raise exception 'WW-MOD-001 module % is switched off', p_module
      using errcode = 'P0001', hint = 'module_off';
  end if;
end $$;

-- ================================================================== the guard

create table app.module_table (
  table_name text primary key,
  module     text not null
);
alter table app.module_table enable row level security;
alter table app.module_table force row level security;
-- No policy: no device role reads it. The owner and the tests do.

-- Row trigger of a guarded table; TG_ARGV[0] is the module. The row's household decides, so a
-- job that writes for many households is refused for exactly those that switched it off.
create function app.module_guard_row() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_row       jsonb := to_jsonb(case when tg_op = 'DELETE' then old else new end);
  v_household uuid  := coalesce((v_row ->> 'household_id')::uuid, app.jwt_household());
begin
  -- Deleting a household or a member takes the module's rows along (cascade) or clears its
  -- name from them (set null), whatever the switch says: such a write arrives from inside
  -- another trigger. An insert never passes this way.
  if tg_op in ('DELETE', 'UPDATE') and pg_trigger_depth() > 1 then
    return case when tg_op = 'DELETE' then old else new end;
  end if;
  if not app.module_on(v_household, tg_argv[0]) then
    raise exception 'WW-MOD-001 module % is switched off', tg_argv[0]
      using errcode = 'P0001', hint = 'module_off';
  end if;
  return case when tg_op = 'DELETE' then old else new end;
end $$;

-- Puts p_table under p_module's switch: the trigger above for writes, and a restrictive policy
-- so the household's devices read nothing while the module is off. Run by migrations only.
create function app.module_guard(p_table regclass, p_module text) returns void
language plpgsql set search_path = '' as $$
declare
  v_name text := (select c.relname from pg_catalog.pg_class c where c.oid = p_table);
begin
  if not exists (select 1 from app.setting_definition where key = 'module.' || p_module) then
    raise exception 'no module %', p_module;
  end if;
  insert into app.module_table (table_name, module) values (v_name, p_module);
  execute format(
    'create trigger module_guard before insert or update or delete on %s
       for each row execute function app.module_guard_row(%L)', p_table, p_module);
  execute format(
    'create policy module_on on %s as restrictive for all to authenticated
       using ((select app.module_on(%L))) with check ((select app.module_on(%L)))',
    p_table, p_module, p_module);
end $$;

revoke execute on function app.module_guard(regclass, text), app.module_guard_row(),
  app.module_on(uuid, text), app.require_module(text) from public, anon, authenticated;
-- The policy of a guarded table runs as the device's role.
revoke execute on function app.module_on(text) from public, anon;
grant execute on function app.module_on(text) to authenticated;

-- ================================================================== announce

-- As in 20261129110000_birthday_list.sql, plus 'modules'.
create or replace function api.server_info()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'api_version', 1,
    'min_app_version', '1.0.0',
    'household_creation', case when app.household_creation_mode() = 'code' then 'token' else 'open' end,
    'claimed', app.server_claimed(),
    'features', jsonb_build_array(
      'calendar', 'ics', 'calendar-import', 'school', 'tasks', 'meals', 'shopping', 'holidays',
      'lighter-day', 'event-templates', 'password-reset', 'claim', 'local-matching', 'event-import',
      'shopping-start', 'event-reminder', 'services', 'trips', 'pack-items', 'birthday-list',
      'modules'
    )
  );
$$;
