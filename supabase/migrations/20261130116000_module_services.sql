-- Wetter und Karten behind its switch (ADR-024, issue #352): a family that switched
-- `module.services` off has no provider called for it, its devices read nothing of the module,
-- and whatever a guardian set up stays stored for the day it is switched on again.
--
--   * app.service_provider and app.service_secret are the module's tables
--     (20261115100000_services.sql) and go under app.module_guard: a write for a household
--     whose module is off is refused with WW-MOD-001 (api.service_provider_set, the call
--     counter of api.service_report), and the household's devices read no row
--     (api.service_providers comes back empty). The keys stay stored. app.service_secret
--     takes the guard's trigger without its read policy (see below).
--   * app.service_cache is NOT guarded, on purpose: it has no household (ADR-023, public facts
--     such as a coordinate's climate shared by the whole server), so no switch of one family
--     can decide over it, and no device role reads it anyway.
--   * api.service_request, the door every provider call passes first (the Edge Functions
--     `services` and `trips` ask it as the caller), reads app.service_provider as its owner,
--     past the guard's policy, so it checks the switch itself: app.require_module('services')
--     after the actor check. The Edge Functions turn that refusal into "no provider is on"
--     (`service_off`, the answer an older app already knows) and contact nobody.
--   * api.service_secrets, read by the service role after the door, answers no key for a
--     household whose module is off: a second lock on the same door.
--   * The export still carries service_provider (ADR-024: off keeps the data, the export holds
--     it); service_secret was never exported and still is not.
--   * There is no job of this module: the call counters start again lazily each day.
--
-- Deleting a household with the module off still works: the guard lets the cascade through.
--
-- api_version: unchanged. An older app that does not know the switch still shows the page;
-- api.service_providers reads empty, api.service_provider_set fails with WW-MOD-001, and the
-- Edge Functions answer `service_off` as for a family with no provider on.
-- Portable: a trigger and a restrictive policy through app.module_guard, two function
-- redefinitions; no superuser right.

select app.module_guard('app.service_provider', 'services');

-- The keys get the guard's trigger and its row in app.module_table, but not its policy: no
-- device role reads or writes app.service_secret at all (no grant, no policy, ADR-023), and
-- it stays without any policy for a device role (315_services asserts it). The same as
-- app.module_guard minus the policy.
insert into app.module_table (table_name, module) values ('service_secret', 'services');
create trigger module_guard before insert or update or delete on app.service_secret
  for each row execute function app.module_guard_row('services');

-- ================================================================== the door

-- As in 20261115100000_services.sql, plus the switch: with the module off the door refuses
-- (WW-MOD-001, hint module_off) and no provider is contacted.
create or replace function api.service_request(p_actor uuid, p_capability text) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare a app.actor_t := app.trip_actor(p_actor);
begin
  perform app.require_module('services');
  if p_capability is null then
    perform app.require_guardian(a);
  elsif p_capability <> all (array['climate', 'forecast', 'geocode', 'route', 'map']) then
    raise exception 'WW-SVC-001 service invalid' using errcode = '22023', hint = 'service_invalid';
  end if;
  return jsonb_build_object(
    'household_id', a.household_id,
    'providers', coalesce((
      select jsonb_agg(jsonb_build_object(
               'provider', p.provider, 'has_key', p.has_key,
               'calls_today', case when p.calls_day = current_date then p.calls_today else 0 end)
             order by p.position, p.provider)
        from app.service_provider p
       where p.household_id = a.household_id and p.enabled
         and (p_capability is null or p_capability = any (p.capabilities))), '[]'::jsonb));
end $$;

-- ================================================================== service role only

-- As in 20261115100000_services.sql, plus the switch: no key of a household whose module is off.
create or replace function api.service_secrets(p_household uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not app.is_service_role() then
    raise exception 'service role required' using errcode = '42501', hint = 'service_role_required';
  end if;
  if not app.module_on(p_household, 'services') then
    return '{}'::jsonb;
  end if;
  return coalesce((
    select jsonb_object_agg(s.provider, s.secret)
      from app.service_secret s
      join app.service_provider p on p.household_id = s.household_id and p.provider = s.provider
     where s.household_id = p_household and p.enabled), '{}'::jsonb);
end $$;
