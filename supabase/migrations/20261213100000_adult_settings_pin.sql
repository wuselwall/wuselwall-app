-- Adults use their own PIN before opening Settings on a shared display.
-- The existing RPCs still support the previous app. A member's verification
-- only returns an expiry to the app and never creates a guardian window.
create or replace function api.guardian_verify_pin(p_profile uuid, p_pin text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  a app.actor_t := app.actor(p_profile);
  v_until timestamptz;
  v_prof app.profile;
  v_fail int;
begin
  select * into v_prof from app.profile
   where id = p_profile and household_id = a.household_id and active and kind = 'adult'
   for update;
  if not found then
    return jsonb_build_object('ok', false, 'reason', 'pin_invalid');
  end if;
  if v_prof.pin_hash is null then
    return jsonb_build_object('ok', false, 'reason', 'pin_not_set');
  end if;

  -- On a personal device app.actor binds the account's own profile. The audit row
  -- records the profile whose PIN was actually entered, as in the previous version.
  a.profile_id := v_prof.id;
  if v_prof.pin_locked_until is not null and v_prof.pin_locked_until > now() then
    return jsonb_build_object('ok', false, 'reason',
      case when v_prof.pin_locked_until = 'infinity' then 'pin_locked' else 'pin_backoff' end,
      'retry_at', case when v_prof.pin_locked_until = 'infinity' then null else v_prof.pin_locked_until end);
  end if;

  if extensions.crypt(p_pin, v_prof.pin_hash) = v_prof.pin_hash then
    update app.profile set pin_failures = 0, pin_locked_until = null where id = v_prof.id;
    v_until := now() + case when a.device_class = 'personal'
                            then interval '15 minutes' else interval '5 minutes' end;
    if v_prof.role = 'guardian' then
      update app.device set guardian_verified_until = v_until,
                            guardian_verified_profile = v_prof.id
       where id = a.device_id and revoked_at is null;
    end if;
    perform app.audit(a, 'profile', v_prof.id, 'pin_verified');
    return jsonb_build_object('ok', true, 'verified_until', v_until);
  end if;

  -- The counter comes from the locked read: no parallel call saw the same value.
  v_fail := v_prof.pin_failures + 1;
  update app.profile set
    pin_failures = v_fail,
    pin_locked_until = case
      when v_fail >= 10 then 'infinity'::timestamptz               -- hard lock
      when v_fail >= 3  then now() + make_interval(secs => 5 * power(2, v_fail - 3))
    end
   where id = v_prof.id;
  perform app.audit(a, 'profile', v_prof.id, 'pin_failed',
                    jsonb_build_object('failures', v_fail));
  return jsonb_build_object('ok', false, 'reason', 'pin_invalid', 'attempts_left', greatest(10 - v_fail, 0));
end $$;

create or replace function api.guardian_set_pin(p_actor uuid, p_new_pin text) returns void
language plpgsql security definer set search_path = '' as $$
declare a app.actor_t := app.actor(p_actor);
begin
  if a.device_class <> 'personal' or not exists (
    select 1 from app.profile where id = a.profile_id and kind = 'adult'
      and auth_user_id = auth.uid()
  ) then
    raise exception 'guardian required' using errcode = '42501', hint = 'guardian_required';
  end if;
  if coalesce(p_new_pin, '') !~ '^[0-9]{6}$' then
    raise exception 'PIN must be 6 digits' using errcode = '22023', hint = 'pin_format';
  end if;
  update app.profile set pin_hash = extensions.crypt(p_new_pin, extensions.gen_salt('bf', 12)),
                         pin_failures = 0, pin_locked_until = null
   where id = a.profile_id;
  perform app.audit(a, 'profile', a.profile_id, 'pin_changed');
end $$;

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
      'modules', 'household-holidays', 'pocket-money', 'adult-settings-pin'
    )
  );
$$;
