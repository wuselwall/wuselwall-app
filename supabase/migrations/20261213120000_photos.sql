-- Photos (specs/32, ADR-025, issue #410): a family's own photo library, read through the
-- family's server.
--
-- A module in the sense of ADR-024, born behind its switch: `module.photos` is OFF by default,
-- also for every family that exists already. The library is contacted by the Edge Function
-- `photos`, never by an app, and only for a household whose guardian connected a source. This
-- migration holds what the database knows of it: which sources a household connected, their
-- address and album, the keys (write only) and the polite call counters. No picture and no list
-- of pictures is ever stored.
--
--   * app.photo_source: one row per household and kind of library (`immich` first): enabled,
--     the library's address (base_url), the chosen album or none for the whole library, whether
--     a key is stored and the last four characters of it, the outcome of the last call, today's
--     call counter. No secret lives here.
--     The address is not for devices (ADR-025: no device learns the library's address). The
--     table's select grant to `authenticated` is a COLUMN grant that names every column except
--     base_url, so a device role that reads app.photo_source.base_url (or `select *`) is refused
--     with 42501; the security_invoker view api.photo_sources names only granted columns. A
--     guardian gets the address from api.photo_source_admin, the Edge Function from the door
--     (both security definer). A later column needs its own grant to be readable.
--   * app.photo_secret: the API keys. RLS enabled and forced, no policy for a device role, no
--     grant to any role: only api.photo_secrets (service role) reads it. Never exported, never
--     audited, never logged.
--   Both are the module's tables (app.module_table) and carry the guard's trigger: a write for a
--   household whose module is off is refused with WW-MOD-001. app.photo_source also gets the
--   guard's restrictive read policy (devices read nothing while off); app.photo_secret takes the
--   trigger without the policy, as app.service_secret does, so it stays without any policy for
--   a device role.
--   * api.photo_sources: what every device of the household reads, the wall and children
--     included. Without base_url.
--   * api.photo_source_set (guardian, not the wall, module on): connects, changes or switches a
--     source. An address is https only, with a host, without userinfo, query or fragment, at
--     most 200 characters; stored with a lower-case host and without a trailing slash. Changing
--     the address without sending a key in the same call removes the stored key: a key is never
--     sent to an address it was not typed for. Changing the address also clears the album
--     unless the same call sends one: an album id of another library means nothing. The audit
--     row never holds the key or the address.
--   * api.photo_source_admin (guardian, not the wall): [{provider, base_url}]; empty while the
--     module is off.
--   * api.photo_request: the door of the Edge Function, run as the calling user before the
--     library is contacted. Any live device of the household may ask for pictures: a personal
--     device (a child's too), a shared device and the wall, the last two also with nobody acting
--     (the slideshow runs while nobody is chosen). With p_admin (test, albums) the actor must be
--     a guardian and the device not the wall. Refuses with WW-MOD-001 while the module is off.
--   * Service role only (`service_role_required` otherwise): api.photo_secrets,
--     api.photo_report.
--   * Settings: module.photos (off), photos.screensaver (on), photos.screensaver_minutes (5,
--     2 to 60), photos.memories (on), photos.trip_weeks (4, 0 to 12; 0 switches them off).
--   * The export carries photo_source without its call counters and bookkeeping (calls_day,
--     calls_today, last_ok_at, last_error); photo_secret is never exported.
--
-- Errors (hint in brackets):
--   WW-PHO-001 photo source invalid (photo_invalid)  a provider id, address, album, key, flag,
--                                                    call count or shape the function refuses
--   WW-MOD-001 (module_off)                          the module is switched off
--   42501 guardian_required / kiosk_forbidden / service_role_required / device_revoked
--
-- api_version: unchanged. Additive: two tables, functions, five settings. An older app knows
-- none of it and sees the switch under Advanced; api.server_info announces 'photos', and a newer
-- app on an older server hides the page. Portable: plain tables, a column grant, a trigger and
-- a restrictive policy through app.module_guard; no superuser right.

-- ================================================================== settings

insert into app.setting_definition (key, scope, type, default_value, constraints, self_service, since_migration) values
  ('module.photos',              'household', 'boolean', 'false', '{}',                  false, '20261213120000'),
  ('photos.screensaver',         'household', 'boolean', 'true',  '{}',                  false, '20261213120000'),
  ('photos.screensaver_minutes', 'household', 'integer', '5',     '{"min":2,"max":60}',  false, '20261213120000'),
  ('photos.memories',            'household', 'boolean', 'true',  '{}',                  false, '20261213120000'),
  ('photos.trip_weeks',          'household', 'integer', '4',     '{"min":0,"max":12}',  false, '20261213120000');

-- ================================================================== tables

create table app.photo_source (
  household_id          uuid not null references app.household on delete cascade,
  provider              text not null check (provider ~ '^[a-z0-9-]{2,40}$'),
  enabled               boolean not null default false,
  -- Normalised by app.photo_base_url: https, a host, no trailing slash.
  base_url              text not null check (length(base_url) between 9 and 200 and base_url like 'https://%'),
  -- One album of the library, or none for the whole library.
  album_id              text check (album_id is null or album_id ~ '^[A-Za-z0-9_-]{1,100}$'),
  album_name            text check (album_name is null or length(album_name) between 1 and 120),
  has_key               boolean not null default false,
  key_hint              text check (key_hint is null or length(key_hint) <= 8),
  last_ok_at            timestamptz,
  last_error            text check (last_error is null or length(last_error) <= 60),
  calls_day             date,
  calls_today           int not null default 0 check (calls_today >= 0),
  updated_at            timestamptz not null default now(),
  updated_by_profile_id uuid references app.profile on delete set null,
  primary key (household_id, provider),
  check ((album_id is null) = (album_name is null))
);

-- The keys of a household. The foreign key makes the key go with its source row.
create table app.photo_secret (
  household_id uuid not null references app.household on delete cascade,
  provider     text not null,
  secret       text not null check (length(secret) between 1 and 500),
  primary key (household_id, provider),
  foreign key (household_id, provider) references app.photo_source on delete cascade
);

alter table app.photo_source enable row level security;
alter table app.photo_secret enable row level security;
alter table app.photo_source force row level security;
alter table app.photo_secret force row level security;

create policy photo_source_read on app.photo_source for select to authenticated
  using (household_id = app.jwt_household() and app.device_ok());
create policy owner_all on app.photo_source to postgres using (true) with check (true);
-- The secret has no policy for a device role at all.
create policy owner_all on app.photo_secret to postgres using (true) with check (true);

revoke all on app.photo_source, app.photo_secret from public, anon, authenticated;
-- Every column except base_url: a device never reads the library's address from the table.
grant select (household_id, provider, enabled, album_id, album_name, has_key, key_hint, last_ok_at,
              last_error, calls_day, calls_today, updated_at, updated_by_profile_id)
  on app.photo_source to authenticated;

-- ================================================================== the switch

select app.module_guard('app.photo_source', 'photos');

-- The keys get the guard's trigger and its row in app.module_table, but not its policy (see the
-- header): the same as app.module_guard minus the policy.
insert into app.module_table (table_name, module) values ('photo_secret', 'photos');
create trigger module_guard before insert or update or delete on app.photo_secret
  for each row execute function app.module_guard_row('photos');

-- ================================================================== internals

-- A library's address as it is stored: `https://host[:port][/path]`. At most 200 characters as
-- typed; https only; a host name (labels of letters, digits and hyphens) or a bracketed IPv6
-- literal; an optional port 1 to 65535; an optional path of unreserved characters. No userinfo
-- (no `@` before the path), no query, no fragment, no blank. The scheme and the host are stored
-- in lower case, trailing slashes are dropped. Whether the host is a public address is checked
-- by the Edge Function at every call, not here.
create function app.photo_base_url(p_value text) returns text
language plpgsql immutable set search_path = '' as $$
declare
  v text := btrim(coalesce(p_value, ''));
  m text[];
begin
  if length(v) not between 1 and 200 then
    raise exception 'WW-PHO-001 photo source invalid' using errcode = '22023', hint = 'photo_invalid';
  end if;
  m := regexp_match(v,
    '^[Hh][Tt][Tt][Pp][Ss]://'
    || '((?:[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?)(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?)*|\[[0-9A-Fa-f:]{2,45}\])'
    || '(?::([0-9]{1,5}))?'
    || '(/[A-Za-z0-9._~!$&()*+,;=:@%/-]*)?$');
  if m is null or (m[2] is not null and m[2]::int not between 1 and 65535) then
    raise exception 'WW-PHO-001 photo source invalid' using errcode = '22023', hint = 'photo_invalid';
  end if;
  return 'https://' || lower(m[1]) || coalesce(':' || (m[2]::int)::text, '') || rtrim(coalesce(m[3], ''), '/');
end $$;

-- ================================================================== api: read

-- What every device of the household reads; no address, and no secret exists in that table. The
-- counter shows today's calls only: a counter of an earlier day reads 0.
create view api.photo_sources with (security_invoker = true) as
  select p.provider, p.enabled, p.album_id, p.album_name, p.has_key, p.key_hint,
         p.last_ok_at, p.last_error,
         case when p.calls_day = current_date then p.calls_today else 0 end as calls_today,
         p.updated_at, p.updated_by_profile_id
    from app.photo_source p;

grant select on api.photo_sources to authenticated;
revoke all on api.photo_sources from anon;

-- ================================================================== api: guardian

-- Connects, changes or switches a source of the household. p_config keys: enabled (boolean),
-- base_url (a string, see app.photo_base_url; '' is refused), key (a string stores it, ''
-- removes it, absent keeps it), album ({id, name} or null for the whole library; id 1 to 100
-- characters of [A-Za-z0-9_-], name 1 to 120). A key that is not sent keeps its stored value on
-- update, unless the address changes: then the stored key is removed, and so is the album
-- unless the call sends one (it belonged to the other library). A new source needs
-- base_url and starts switched off unless enabled is sent. The audit row says only that the
-- address or the key was set, changed or removed, never what they are.
create function api.photo_source_set(p_actor uuid, p_provider text, p_config jsonb)
returns void language plpgsql security definer set search_path = '' as $$
declare
  a            app.actor_t := app.actor(p_actor);
  v_old        app.photo_source;
  v_found      boolean;
  v_enabled    boolean;
  v_url        text;
  v_url_new    boolean;
  v_album_id   text;
  v_album_name text;
  v_key        text;
  v_has_key    boolean;
  v_hint       text;
  v_key_note   text;
  v_diff       jsonb;
begin
  perform app.require_module('photos');
  if a.device_class = 'kiosk' then
    raise exception 'not allowed on a kiosk' using errcode = '42501', hint = 'kiosk_forbidden';
  end if;
  perform app.require_guardian(a);
  if p_provider is null or p_provider !~ '^[a-z0-9-]{2,40}$' or jsonb_typeof(p_config) is distinct from 'object' then
    raise exception 'WW-PHO-001 photo source invalid' using errcode = '22023', hint = 'photo_invalid';
  end if;

  -- One writer per household and source at a time.
  perform pg_advisory_xact_lock(hashtextextended('photo_source:' || a.household_id::text || ':' || p_provider, 0));
  select * into v_old from app.photo_source where household_id = a.household_id and provider = p_provider;
  v_found := found;

  if p_config ? 'enabled' and jsonb_typeof(p_config -> 'enabled') is distinct from 'boolean' then
    raise exception 'WW-PHO-001 photo source invalid' using errcode = '22023', hint = 'photo_invalid';
  end if;
  v_enabled := case when p_config ? 'enabled' then (p_config ->> 'enabled')::boolean
                    else coalesce(v_old.enabled, false) end;

  -- The address: a new source needs one.
  if p_config ? 'base_url' then
    if jsonb_typeof(p_config -> 'base_url') is distinct from 'string' then
      raise exception 'WW-PHO-001 photo source invalid' using errcode = '22023', hint = 'photo_invalid';
    end if;
    v_url := app.photo_base_url(p_config ->> 'base_url');
  elsif v_found then
    v_url := v_old.base_url;
  else
    raise exception 'WW-PHO-001 photo source invalid' using errcode = '22023', hint = 'photo_invalid';
  end if;
  v_url_new := v_found and v_url <> v_old.base_url;

  -- The album: {id, name}, or null for the whole library. Not sent: kept, unless the address
  -- changed (then it is the other library's album, and none is left).
  if p_config ? 'album' then
    if jsonb_typeof(p_config -> 'album') = 'null' then
      v_album_id := null;
      v_album_name := null;
    elsif jsonb_typeof(p_config -> 'album') = 'object'
          and jsonb_typeof(p_config -> 'album' -> 'id') = 'string'
          and jsonb_typeof(p_config -> 'album' -> 'name') = 'string' then
      v_album_id := p_config -> 'album' ->> 'id';
      v_album_name := btrim(p_config -> 'album' ->> 'name');
      if v_album_id !~ '^[A-Za-z0-9_-]{1,100}$' or length(v_album_name) not between 1 and 120 then
        raise exception 'WW-PHO-001 photo source invalid' using errcode = '22023', hint = 'photo_invalid';
      end if;
    else
      raise exception 'WW-PHO-001 photo source invalid' using errcode = '22023', hint = 'photo_invalid';
    end if;
  elsif not v_url_new then
    v_album_id := v_old.album_id;
    v_album_name := v_old.album_name;
  end if;

  -- The key: a string stores it, '' removes it, absent keeps it. Anything else is refused.
  v_has_key := coalesce(v_old.has_key, false);
  v_hint    := v_old.key_hint;
  if p_config ? 'key' then
    if jsonb_typeof(p_config -> 'key') is distinct from 'string' then
      raise exception 'WW-PHO-001 photo source invalid' using errcode = '22023', hint = 'photo_invalid';
    end if;
    v_key := btrim(p_config ->> 'key');
    if (p_config ->> 'key') = '' then
      v_has_key := false;
      v_hint := null;
      v_key_note := 'removed';
    elsif length(v_key) not between 1 and 500 then
      raise exception 'WW-PHO-001 photo source invalid' using errcode = '22023', hint = 'photo_invalid';
    else
      v_has_key := true;
      v_hint := case when length(v_key) >= 12 then '…' || right(v_key, 4) else '…' end;
      v_key_note := 'set';
    end if;
  elsif v_url_new and v_has_key then
    -- Another address without a key for it: the key typed for the old address goes.
    v_has_key := false;
    v_hint := null;
    v_key_note := 'removed';
  end if;

  insert into app.photo_source as p (household_id, provider, enabled, base_url, album_id, album_name,
                                     has_key, key_hint, updated_at, updated_by_profile_id)
  values (a.household_id, p_provider, v_enabled, v_url, v_album_id, v_album_name, v_has_key, v_hint,
          now(), a.profile_id)
  on conflict (household_id, provider) do update set
    enabled = excluded.enabled, base_url = excluded.base_url, album_id = excluded.album_id,
    album_name = excluded.album_name, has_key = excluded.has_key, key_hint = excluded.key_hint,
    updated_at = now(), updated_by_profile_id = excluded.updated_by_profile_id;

  if v_key_note = 'set' then
    insert into app.photo_secret (household_id, provider, secret)
    values (a.household_id, p_provider, v_key)
    on conflict (household_id, provider) do update set secret = excluded.secret;
  elsif v_key_note = 'removed' then
    delete from app.photo_secret where household_id = a.household_id and provider = p_provider;
  end if;

  v_diff := jsonb_build_object('provider', p_provider, 'enabled', v_enabled, 'album_id', v_album_id);
  if not v_found then
    v_diff := v_diff || jsonb_build_object('base_url', 'set');
  elsif v_url_new then
    v_diff := v_diff || jsonb_build_object('base_url', 'changed');
  end if;
  if v_key_note is not null then
    v_diff := v_diff || jsonb_build_object('key', v_key_note);
  end if;
  perform app.audit(a, 'photo_source', a.household_id,
                    case when v_found then 'update' else 'create' end, v_diff);
  perform app.broadcast(a.household_id, 'settings');
end $$;

-- The addresses of the household's sources, for the guardian's settings page:
-- [{provider, base_url}]. Empty while the module is off, as the view is.
create function api.photo_source_admin(p_actor uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare a app.actor_t := app.actor(p_actor);
begin
  if a.device_class = 'kiosk' then
    raise exception 'not allowed on a kiosk' using errcode = '42501', hint = 'kiosk_forbidden';
  end if;
  perform app.require_guardian(a);
  if not app.module_on(a.household_id, 'photos') then
    return '[]'::jsonb;
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object('provider', p.provider, 'base_url', p.base_url) order by p.provider)
      from app.photo_source p
     where p.household_id = a.household_id), '[]'::jsonb);
end $$;

-- ================================================================== api: the door

-- The door of the Edge Function `photos`: asked as the calling user before the library is
-- contacted. Without p_admin any live device of the household passes: a personal device (the
-- acting profile is its own, a child's too), and a shared device or the wall either with an
-- acting profile of the household or with none (the slideshow covers a display nobody is using).
-- With p_admin (the test and albums actions) the actor must be a guardian and the device not the
-- wall. With the module off the door refuses (WW-MOD-001) and nobody is contacted. Answers
-- {household_id, sources: [{provider, base_url, album_id, has_key, calls_today}]}: the enabled
-- sources (all of them for p_admin), by name. The Edge Function never passes base_url on to a
-- device. Writes nothing: a read with a door check.
create function api.photo_request(p_actor uuid, p_admin boolean) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  a     app.actor_t;
  v_dev app.device;
  v_hh  uuid;
begin
  if coalesce(p_admin, false) then
    a := app.actor(p_actor);
    v_hh := a.household_id;
  else
    select * into v_dev from app.device where id = app.jwt_device() and household_id = app.jwt_household();
    if found and v_dev.revoked_at is null and v_dev.class in ('kiosk', 'shared') and p_actor is null
       and not exists (select 1 from app.household h where h.id = v_dev.household_id and h.deleted_at is not null) then
      v_hh := v_dev.household_id;
    else
      -- Everything else is app.actor's to judge: a revoked or unknown device, a deleted
      -- household, a profile of another household.
      a := app.actor(p_actor);
      v_hh := a.household_id;
    end if;
  end if;
  perform app.require_module('photos');
  if coalesce(p_admin, false) then
    if a.device_class = 'kiosk' then
      raise exception 'not allowed on a kiosk' using errcode = '42501', hint = 'kiosk_forbidden';
    end if;
    perform app.require_guardian(a);
  end if;
  return jsonb_build_object(
    'household_id', v_hh,
    'sources', coalesce((
      select jsonb_agg(jsonb_build_object(
               'provider', p.provider, 'base_url', p.base_url, 'album_id', p.album_id, 'has_key', p.has_key,
               'calls_today', case when p.calls_day = current_date then p.calls_today else 0 end)
             order by p.provider)
        from app.photo_source p
       where p.household_id = v_hh and (p.enabled or coalesce(p_admin, false))), '[]'::jsonb));
end $$;

-- ================================================================== service role only

-- {provider: key} of the household's sources that have a key; none while the module is off.
-- A source that is switched off is included: the guardian's test may ask it (the door decides
-- which sources a request may use).
create function api.photo_secrets(p_household uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not app.is_service_role() then
    raise exception 'service role required' using errcode = '42501', hint = 'service_role_required';
  end if;
  if p_household is null or not app.module_on(p_household, 'photos') then
    return '{}'::jsonb;
  end if;
  return coalesce((
    select jsonb_object_agg(s.provider, s.secret)
      from app.photo_secret s
     where s.household_id = p_household), '{}'::jsonb);
end $$;

-- Adds p_calls (0 to 1000) calls of a source to the day's counter and records the outcome: a
-- new day starts the counter again, a success sets last_ok_at and clears last_error, a failure
-- keeps a short code in last_error. Answers {calls_today}. Refused with WW-MOD-001 for a
-- household whose module is off (the guard of the table).
create function api.photo_report(p_household uuid, p_provider text, p_calls int, p_ok boolean, p_error text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_calls int;
begin
  if not app.is_service_role() then
    raise exception 'service role required' using errcode = '42501', hint = 'service_role_required';
  end if;
  if p_ok is null or p_calls is null or p_calls not between 0 and 1000 then
    raise exception 'WW-PHO-001 photo source invalid' using errcode = '22023', hint = 'photo_invalid';
  end if;
  update app.photo_source p set
    calls_today = case when p.calls_day is distinct from current_date then p_calls else p.calls_today + p_calls end,
    calls_day   = current_date,
    last_ok_at  = case when p_ok then now() else p.last_ok_at end,
    last_error  = case when p_ok then null else left(coalesce(nullif(btrim(p_error), ''), 'error'), 60) end
   where p.household_id = p_household and p.provider = p_provider
  returning p.calls_today into v_calls;
  if not found then
    raise exception 'WW-PHO-001 photo source invalid' using errcode = '22023', hint = 'photo_invalid';
  end if;
  return jsonb_build_object('calls_today', v_calls);
end $$;

-- ================================================================== grants

revoke all on function api.photo_source_set(uuid, text, jsonb), api.photo_source_admin(uuid),
  api.photo_request(uuid, boolean) from public, anon;
grant execute on function api.photo_source_set(uuid, text, jsonb), api.photo_source_admin(uuid),
  api.photo_request(uuid, boolean) to authenticated;

-- The service role only. New functions are executable by PUBLIC unless revoked.
revoke all on function api.photo_secrets(uuid), api.photo_report(uuid, text, int, boolean, text)
  from public, anon, authenticated;
grant execute on function api.photo_secrets(uuid), api.photo_report(uuid, text, int, boolean, text)
  to service_role;

-- Internal.
revoke all on function app.photo_base_url(text) from public, anon, authenticated, service_role;

-- ================================================================== export

-- The source rows go with the family's data, the address included (only a guardian exports),
-- without what is only bookkeeping. The keys (app.photo_secret) are never exported.
insert into app.export_table (name, position, omit, keep) values
  ('photo_source', 410, array['calls_day', 'calls_today', 'last_ok_at', 'last_error'], null);

-- ================================================================== announce

-- As in 20261213100000_adult_settings_pin.sql (the newest definition before this one), plus
-- 'photos': an app on an older server hides the page.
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
      'modules', 'household-holidays', 'pocket-money', 'adult-settings-pin', 'wall-wishes', 'photos'
    )
  );
$$;
