-- Siri und Assistenten behind the family's switch (ADR-024, issue #353; specs/12 "Switching the
-- module off").
--
-- The module `assistants` is the per-person keys an Apple Shortcut ("wws_…") or an assistant over
-- MCP ("wwa_…", on hold) sends to the `shortcuts` and `mcp` Edge Functions. Its one table is
-- app.shortcut_token (20261016110000_shortcuts.sql, the column `kind` from
-- 20261016120000_assistant_keys.sql). While a guardian has switched the module off:
--
--   * app.shortcut_token is guarded (app.module_guard): the household's devices read no key
--     (api.shortcut_tokens is empty), and creating or revoking a key fails with WW-MOD-001. The
--     keys stay stored and work again once the module is on.
--   * app.key_actor, the first step of every call a key makes (api.shortcut_context,
--     api.shortcut_shopping_add, api.shortcut_task_complete, api.mcp_context, api.mcp_propose),
--     refuses a working key of such a household with WW-MOD-001 (hint module_off) before it
--     counts the use or anything else runs. An unknown, revoked or foreign key keeps its one
--     answer, WW-SHC-001, so keys still cannot be probed.
--   * api.assistants_off(token, kind) lets the two Edge Functions refuse at their entry, in the
--     household's language: it answers the household's locale for a working key of a household
--     that switched the module off, and null otherwise (an unknown key included: the key's own
--     call then answers as before). The service role only.
--   * A key stops with its holder or its family (shortcut_tokens_follow_profile and
--     _follow_household revoke it). The guard refuses that update while the module is off, which
--     would stop a member's deactivation, leaving, account deletion and a family's deletion, all
--     core. While off, the two triggers therefore delete the keys they would have revoked (a
--     delete from inside a trigger passes the guard, as cascades do): such a key is never usable
--     again either way, and a restored family or a re-activated member does not get it back.
--     While on, they revoke as before.
--
-- Not guarded: app.proposal (20261022100000_proposals.sql) belongs to the timetable import
-- (module school) even though an assistant may write one through api.mcp_propose; that call is
-- refused earlier, by app.key_actor. The household export still carries the keys (it reads as
-- the owner). The module has no job.
--
-- api_version: unchanged. Additive: one new api function for the service role, two triggers'
-- bodies and app.key_actor's check; an older app reads an empty key list and sees a general
-- failure when it creates or revokes a key while the module is off.
-- Portable: plain plpgsql, no superuser right.

select app.module_guard('app.shortcut_token', 'assistants');

-- ------------------------------------------------------------------ the keys' first step

-- As in 20261016120000_assistant_keys.sql, plus the module's switch after the key proved itself
-- and before its use is counted.
create or replace function app.key_actor(p_token text, p_kind text, p_write boolean) returns app.actor_t
language plpgsql security definer set search_path = '' as $$
declare
  t       app.shortcut_token;
  p       app.profile;
  v_today date;
begin
  select k.* into t from app.shortcut_token k
    join app.household h on h.id = k.household_id and h.deleted_at is null
   where k.token_hash = encode(extensions.digest(coalesce(p_token, ''), 'sha256'), 'hex')
     and k.revoked_at is null and k.kind = p_kind
   for update of k;
  if found then
    select * into p from app.profile where id = t.profile_id and household_id = t.household_id and active;
  end if;
  if t.id is null or p.id is null then
    raise exception 'WW-SHC-001 shortcut token invalid' using errcode = '42501', hint = 'shortcut_token_invalid';
  end if;
  if not app.module_on(t.household_id, 'assistants') then
    raise exception 'WW-MOD-001 module assistants is switched off'
      using errcode = 'P0001', hint = 'module_off';
  end if;

  if p_write then
    if t.kind <> 'shortcut' then
      raise exception 'read only' using errcode = '42501', hint = 'key_read_only';
    end if;
    v_today := app.tasks_today(t.household_id);
    if t.writes_on = v_today and t.writes_count >= app.shortcut_daily_writes() then
      raise exception 'WW-SHC-002 daily limit reached' using errcode = '54000', hint = 'shortcut_rate_limited';
    end if;
    update app.shortcut_token
       set writes_count = case when writes_on = v_today then writes_count + 1 else 1 end,
           writes_on = v_today
     where id = t.id;
  end if;
  update app.shortcut_token set last_used_at = now(), use_count = use_count + 1 where id = t.id;

  return case t.kind
    when 'assistant' then row(t.household_id, p.id, p.role, null::uuid, 'assistant', 'mcp',
                              null::timestamptz, null::uuid)::app.actor_t
    else row(t.household_id, p.id, p.role, null::uuid, 'shortcut', 'shortcut',
             null::timestamptz, null::uuid)::app.actor_t
  end;
end $$;

revoke all on function app.key_actor(text, text, boolean) from public, anon, authenticated;

-- ------------------------------------------------------------------ the Edge Functions' entry

-- The household's locale when [p_token] is a working key of [p_kind] whose household switched the
-- module off; null for every other key, unknown ones included. Counts nothing and changes nothing.
create function api.assistants_off(p_token text, p_kind text) returns text
language sql stable security definer set search_path = '' as $$
  select h.locale
    from app.shortcut_token k
    join app.household h on h.id = k.household_id and h.deleted_at is null
    join app.profile p on p.id = k.profile_id and p.household_id = k.household_id and p.active
   where k.token_hash = encode(extensions.digest(coalesce(p_token, ''), 'sha256'), 'hex')
     and k.revoked_at is null and k.kind = p_kind
     and not app.module_on(h.id, 'assistants')
$$;

revoke all on function api.assistants_off(text, text) from public, anon, authenticated;
grant execute on function api.assistants_off(text, text) to service_role;

-- ------------------------------------------------------------------ closed doors, also while off

-- As in 20261016110000_shortcuts.sql; while the module is off, the keys are deleted instead of
-- revoked (the guard refuses the update; see the head of this file).
create or replace function app.shortcut_tokens_follow_profile() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if (old.active and not new.active)
     or (old.auth_user_id is not null and new.auth_user_id is null) then
    if app.module_on(new.household_id, 'assistants') then
      update app.shortcut_token set revoked_at = now()
       where profile_id = new.id and revoked_at is null;
    else
      delete from app.shortcut_token where profile_id = new.id and revoked_at is null;
    end if;
  end if;
  return new;
end $$;

-- As in 20261016110000_shortcuts.sql, with the same change.
create or replace function app.shortcut_tokens_follow_household() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if old.deleted_at is null and new.deleted_at is not null then
    if app.module_on(new.id, 'assistants') then
      update app.shortcut_token set revoked_at = now()
       where household_id = new.id and revoked_at is null;
    else
      delete from app.shortcut_token where household_id = new.id and revoked_at is null;
    end if;
  end if;
  return new;
end $$;

revoke all on function app.shortcut_tokens_follow_profile(), app.shortcut_tokens_follow_household()
  from public, anon, authenticated;
