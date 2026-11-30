-- The Stundenplan behind its switch (ADR-024, issue #349; specs/15 "Switching the module off").
--
-- A family that switches module.school off keeps its timetables: this migration only hides them
-- and refuses changes until the module is on again (20261130100000_modules.sql).
--
--   * Guarded (app.module_guard): the module's own tables, created by 20261013160000_school.sql
--     (school, school_period, school_term, subject, timetable, timetable_lesson,
--     timetable_exception), 20261022100000_proposals.sql (proposal: the timetable proposals of the
--     import) and 20261117100000_pack_items.sql (pack_item). While off, every write to them
--     answers WW-MOD-001 (hint module_off) and the household's devices read none of their rows,
--     so every api view of the module (api.schools … api.pack_items, api.proposals) and the Edge
--     Functions that read as the caller (school-week, board-week, occurrences, search, trips)
--     see no school and project no lessons.
--   * Not guarded, and why:
--       - app.school_holiday: the household's holidays, Ferien and public holidays, imported from
--         the holiday cache or entered by hand. Regions and holidays are core (ADR-024): the
--         calendar's month view, the wall, trips and the holiday import read them with the
--         Stundenplan off. Its school_id keeps pointing at a hidden school; nothing reads it then.
--       - app.timetable_scan_attempt: a rate limit per account, without a household. The scan's
--         claim (api.timetable_scan_claim) requires the module instead.
--   * Functions that read the module's tables as the owner, past the restrictive policy, skip
--     their school part while the module is off (bodies copied, one change each):
--       - api.ics_feed (from 20261025100000_lighter_day_dates_fixes.sql): no school days or
--         lessons in a subscribed feed; the token's filter is kept for when the module returns.
--       - api.shortcut_context (from 20261117100000_pack_items.sql) and api.mcp_context (from
--         20261019110000_usual_week.sql): through app.school_context, the 'school' part keeps its
--         shape with empty lists (no schools, terms, subjects, timetables, lessons, exceptions)
--         and 'pack' is empty, so Siri answers "no timetable" instead of failing. The holidays
--         and the public holiday cache stay in it: they are core.
--       - api.getting_started (from 20261014140000_getting_started.sql): no "Stundenplan" step.
--       - api.timetable_scan_claim (from 20261102120000_rate_limits.sql): requires the module.
--   * Unchanged on purpose: the export (api.household_export_page reads as the owner, so it
--     still carries the module's tables: off keeps the data, ADR-024), api.mcp_propose (its
--     insert is refused by the guard), the holiday functions (core), and the deletion of a
--     household or a member (the guard lets cascades through).
--   * No job of the server reads or writes the module's tables: the packing reminder is planned
--     by the app on the phone (notify.packing_reminder), and the app plans none while the module
--     is off.
--
-- api_version: unchanged. An older app that does not know the switch reads an empty Stundenplan
-- and gets WW-MOD-001 for a write, which it shows as a general failure.
-- Portable: triggers and restrictive policies of 20261130100000, plain functions, no superuser
-- right.

-- ================================================================== the guard

select app.module_guard('app.school', 'school');
select app.module_guard('app.school_period', 'school');
select app.module_guard('app.school_term', 'school');
select app.module_guard('app.subject', 'school');
select app.module_guard('app.timetable', 'school');
select app.module_guard('app.timetable_lesson', 'school');
select app.module_guard('app.timetable_exception', 'school');
select app.module_guard('app.proposal', 'school');
select app.module_guard('app.pack_item', 'school');

-- ================================================================== the assistants' context

-- The answer of app.key_context (and the shortcuts' 'pack') as a household without the
-- Stundenplan sees it: the 'school' part with the module's lists empty, its holidays and the
-- public holiday cache kept (core), and no things to bring. Unchanged while the module is on.
create function app.school_context(p_household uuid, p_ctx jsonb) returns jsonb
language sql stable security definer set search_path = '' as $$
  select case
    when app.module_on(p_household, 'school') then p_ctx
    else p_ctx
      || case when p_ctx ? 'school' then jsonb_build_object('school', (p_ctx -> 'school') || jsonb_build_object(
            'schools', '[]'::jsonb, 'periods', '[]'::jsonb, 'terms', '[]'::jsonb,
            'subjects', '[]'::jsonb, 'timetables', '[]'::jsonb, 'lessons', '[]'::jsonb,
            'exceptions', '[]'::jsonb))
              else '{}'::jsonb end
      || case when p_ctx ? 'pack' then jsonb_build_object('pack', '[]'::jsonb) else '{}'::jsonb end
  end
$$;
revoke all on function app.school_context(uuid, jsonb) from public, anon, authenticated;

-- As in 20261117100000_pack_items.sql, the answer through app.school_context.
create or replace function api.shortcut_context(p_token text, p_parts text[], p_from date default null,
                                                p_days int default 1)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  a     app.actor_t := app.shortcut_actor(p_token);
  v_out jsonb;
begin
  -- A shortcut reads what its answers need; the assistant's wider parts are not for it.
  v_out := app.key_context(a, array(select x from unnest(p_parts) x
                                     where x in ('calendar', 'school', 'meals', 'tasks')),
                           p_from, p_days);
  if 'school' = any(p_parts) then
    v_out := v_out || jsonb_build_object('pack', (
      select coalesce(jsonb_agg(jsonb_build_object('id', i.id, 'member_id', i.profile_id,
                                                   'date', i.on_date, 'title', i.title)
                                order by i.on_date, i.created_at, i.id), '[]'::jsonb)
        from app.pack_item i
       where i.household_id = a.household_id
         and i.on_date between (v_out #>> '{window,from}')::date and (v_out #>> '{window,to}')::date));
  end if;
  return app.school_context(a.household_id, v_out);
end $$;

-- As in 20261019110000_usual_week.sql, both answers through app.school_context.
create or replace function api.mcp_context(p_token text, p_parts text[], p_from date default null, p_days int default 1)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare a app.actor_t := app.key_actor(p_token, 'assistant', false);
begin
  if 'usual' = any(p_parts) then
    return app.school_context(a.household_id, app.key_context(a, p_parts, p_from, p_days) || jsonb_build_object(
      'usual_weeks', (select coalesce(jsonb_agg(to_jsonb(v) order by v.profile_id), '[]'::jsonb)
                        from api.usual_weeks v
                       where v.profile_id in (select p.id from app.profile p
                                               where p.household_id = a.household_id and p.active))));
  end if;
  return app.school_context(a.household_id, app.key_context(a, p_parts, p_from, p_days));
end $$;

-- ================================================================== the subscribed feed

-- As in 20261025100000_lighter_day_dates_fixes.sql, the school days only while the module is on.
create or replace function api.ics_feed(p_token text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  t           app.calendar_feed_token;
  h           app.household;
  v_today     date;
  v_events    jsonb;
  v_overrides jsonb;
  v_attendees jsonb;
  v_revision  bigint;
  v_from      date;
  v_to        date;
  v_profiles  uuid[];
  v_terms     uuid[];
  v_timetables uuid[];
  v_school    jsonb := null;
  v_members   jsonb := null;
  v_external  jsonb := null;
  v_birthdays jsonb;
begin
  update app.calendar_feed_token
     set last_fetched_at = now(), fetch_count = fetch_count + 1
   where token_hash = encode(extensions.digest(p_token, 'sha256'), 'hex')
     and revoked_at is null
  returning * into t;
  if not found then
    return null;
  end if;

  select * into h from app.household where id = t.household_id;
  v_today := (now() at time zone h.timezone)::date;

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', e.id, 'calendar_id', e.calendar_id, 'title', e.title, 'description', e.description,
           'location', e.location, 'kind', e.kind, 'presence_state', e.presence_state, 'status', e.status,
           'importance', e.importance, 'is_all_day', e.is_all_day, 'starts_at', e.starts_at,
           'ends_at', e.ends_at, 'start_date', e.start_date, 'end_date', e.end_date, 'timezone', e.timezone,
           'rrule', e.rrule, 'rdates', e.rdates, 'exdates', e.exdates, 'uid', e.uid, 'sequence', e.sequence,
           'created_by_profile_id', e.created_by_profile_id, 'created_at', e.created_at,
           'updated_at', e.updated_at,
           'attendee_ids', coalesce((select jsonb_agg(a.profile_id order by p.sort_order, p.id)
                                       from app.event_attendee a
                                       join app.profile p on p.id = a.profile_id
                                      where a.event_id = e.id), '[]'::jsonb),
           'deleted', e.deleted_at is not null
         ) order by e.uid), '[]'::jsonb)
    into v_events
    from app.feed_matching_events(t, v_today) e;

  select coalesce(jsonb_agg(jsonb_build_object(
           'event_id', o.event_id, 'recurrence_id', o.recurrence_id, 'is_cancelled', o.is_cancelled,
           'title', o.title, 'starts_at', o.starts_at, 'ends_at', o.ends_at, 'start_date', o.start_date,
           'end_date', o.end_date, 'location', o.location, 'status', o.status
         ) order by o.event_id, o.recurrence_id), '[]'::jsonb)
    into v_overrides
    from app.event_override o
   where o.event_id in (select m.id from app.feed_matching_events(t, v_today) m);

  select coalesce(jsonb_object_agg(p.id::text, p.display_name), '{}'::jsonb)
    into v_attendees
    from app.profile p
   where p.id in (select a.profile_id from app.event_attendee a
                   where a.event_id in (select m.id from app.feed_matching_events(t, v_today) m));

  select extract(epoch from greatest(
           (select max(e.updated_at) from app.event e where e.household_id = t.household_id),
           t.created_at))::bigint
    into v_revision;

  -- The school days (specs/15). Only for the two modes that emit them, and only while the
  -- household has the Stundenplan on: this function reads as the owner, past the guard.
  if t.filter ->> 'school' in ('day', 'lessons') and app.module_on(t.household_id, 'school') then
    v_from := v_today - 30;
    v_to := v_today + 120;

    -- Empty profile list = every child of the household; otherwise the named profiles.
    select coalesce(array_agg(p.id order by p.id), '{}'::uuid[]) into v_profiles
      from app.profile p
     where p.household_id = t.household_id
       and ((jsonb_array_length(t.filter -> 'profile_ids') = 0 and p.kind = 'child' and p.active)
            or p.id in (select j.v::uuid from jsonb_array_elements_text(t.filter -> 'profile_ids') as j(v)));

    select coalesce(array_agg(te.id order by te.id), '{}'::uuid[]) into v_terms
      from app.school_term te
     where te.household_id = t.household_id
       and te.starts_on <= v_to and te.ends_on >= v_from;

    select coalesce(array_agg(tt.id order by tt.id), '{}'::uuid[]) into v_timetables
      from app.timetable tt
     where tt.household_id = t.household_id
       and tt.profile_id = any(v_profiles)
       and tt.term_id = any(v_terms)
       and tt.valid_from <= v_to
       and (tt.valid_to is null or tt.valid_to >= v_from);

    v_school := jsonb_build_object(
      'schools', (select coalesce(jsonb_agg(jsonb_build_object(
                    'id', s.id, 'name', s.name, 'state_code', s.state_code, 'timezone', s.timezone,
                    'created_at', s.created_at) order by s.id), '[]'::jsonb)
                    from app.school s where s.household_id = t.household_id),
      'periods', (select coalesce(jsonb_agg(jsonb_build_object(
                    'id', sp.id, 'school_id', sp.school_id, 'index', sp.index, 'label', sp.label,
                    'starts_at', sp.starts_at, 'ends_at', sp.ends_at, 'kind', sp.kind) order by sp.id), '[]'::jsonb)
                    from app.school_period sp where sp.household_id = t.household_id),
      'terms', (select coalesce(jsonb_agg(jsonb_build_object(
                    'id', te.id, 'school_id', te.school_id, 'name', te.name, 'starts_on', te.starts_on,
                    'ends_on', te.ends_on, 'ab_anchor_week', te.ab_anchor_week, 'is_current', te.is_current)
                    order by te.id), '[]'::jsonb)
                  from app.school_term te where te.id = any(v_terms)),
      'subjects', (select coalesce(jsonb_agg(jsonb_build_object(
                    'id', sj.id, 'name', sj.name, 'short_name', sj.short_name, 'tint', sj.tint,
                    'icon_key', sj.icon_key, 'equipment_note', sj.equipment_note,
                    'notable_default', sj.notable_default) order by sj.id), '[]'::jsonb)
                    from app.subject sj where sj.household_id = t.household_id),
      'timetables', (select coalesce(jsonb_agg(jsonb_build_object(
                    'id', tt.id, 'profile_id', tt.profile_id, 'school_id', tt.school_id, 'term_id', tt.term_id,
                    'class_label', tt.class_label, 'week_cycle', tt.week_cycle, 'valid_from', tt.valid_from,
                    'valid_to', tt.valid_to, 'source', tt.source, 'source_ref', tt.source_ref,
                    'updated_at', tt.updated_at) order by tt.id), '[]'::jsonb)
                     from app.timetable tt where tt.id = any(v_timetables)),
      'lessons', (select coalesce(jsonb_agg(jsonb_build_object(
                    'id', l.id, 'timetable_id', l.timetable_id, 'weekday', l.weekday,
                    'period_index', l.period_index, 'starts_at', l.starts_at, 'ends_at', l.ends_at,
                    'subject_id', l.subject_id, 'kind', l.kind, 'title', l.title, 'teacher', l.teacher,
                    'room', l.room, 'week_parity', l.week_parity, 'is_notable', l.is_notable,
                    'note', l.note) order by l.id), '[]'::jsonb)
                    from app.timetable_lesson l where l.timetable_id = any(v_timetables)),
      'exceptions', (select coalesce(jsonb_agg(jsonb_build_object(
                    'id', x.id, 'timetable_id', x.timetable_id, 'on_date', x.on_date,
                    'period_index', x.period_index, 'kind', x.kind, 'subject_id', x.subject_id,
                    'teacher', x.teacher, 'room', x.room, 'starts_at', x.starts_at, 'ends_at', x.ends_at,
                    'note', x.note, 'created_by_profile_id', x.created_by_profile_id) order by x.id), '[]'::jsonb)
                     from app.timetable_exception x
                    where x.timetable_id = any(v_timetables)
                      and x.on_date between v_from and v_to),
      'holidays', (select coalesce(jsonb_agg(jsonb_build_object(
                    'id', hd.id, 'school_id', hd.school_id, 'name', hd.name, 'starts_on', hd.starts_on,
                    'ends_on', hd.ends_on, 'kind', hd.kind, 'source', hd.source, 'source_url', hd.source_url)
                    order by hd.id), '[]'::jsonb)
                    from app.school_holiday hd
                   where hd.household_id = t.household_id
                     and hd.starts_on <= v_to and hd.ends_on >= v_from));

    v_members := (select coalesce(jsonb_object_agg(p.id::text, p.display_name), '{}'::jsonb)
                    from app.profile p where p.id = any(v_profiles));
  end if;

  -- The subscribed calendars (FR-1.9): the household's active imported occurrences, with the
  -- members of their calendar. The profile filter is applied by the renderer (ics.ts), where it is
  -- tested. Only the hash of each UID leaves the database: the feed names its events by it.
  if t.filter ->> 'subscribed' = 'true' then
    select coalesce(jsonb_agg(jsonb_build_object(
             'calendar_id', o.calendar_id, 'uid_hash', encode(extensions.digest(o.uid, 'sha256'), 'hex'),
             'member_ids', to_jsonb(c.member_ids),
             'starts_at', o.starts_at, 'ends_at', o.ends_at, 'all_day', o.all_day,
             'start_date', o.start_date, 'end_date', o.end_date, 'title', o.title, 'location', o.location
           ) order by o.calendar_id, o.uid, o.starts_at nulls first, o.start_date nulls first, o.id), '[]'::jsonb)
      into v_external
      from app.external_occurrence o
      join app.external_calendar c on c.id = o.calendar_id
     where o.household_id = t.household_id
       and c.active;
  end if;

  -- The birthdays (specs/27): projected like a holiday, one yearly event per member. The token's
  -- filter (members, kinds, calendars) is applied by the renderer (ics.ts), where it is tested.
  select coalesce(jsonb_agg(jsonb_build_object(
           'profile_id', p.id, 'name', p.display_name, 'birthday', p.birthday)
           order by p.sort_order, p.id), '[]'::jsonb)
    into v_birthdays
    from app.profile p
   where p.household_id = t.household_id and p.active and p.birthday is not null;

  return jsonb_build_object(
    'household', jsonb_build_object('name', h.name, 'timezone', h.timezone, 'locale', h.locale),
    'filter', t.filter,
    'revision', v_revision,
    'events', v_events,
    'overrides', v_overrides,
    'attendees', v_attendees,
    'birthdays', v_birthdays)
    || case when v_school is null then '{}'::jsonb
            else jsonb_build_object('school', v_school, 'members', v_members) end
    || case when v_external is null then '{}'::jsonb
            else jsonb_build_object('external', v_external) end;
end $$;

-- ================================================================== getting started

-- As in 20261014140000_getting_started.sql, the "Stundenplan" step only while the module is on.
create or replace function api.getting_started(p_actor uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  a         app.actor_t := app.actor(p_actor);
  v_out     jsonb := '[]'::jsonb;
  v_guards  int;
  v_child   boolean;
  v_tablet  boolean;
  v_kiosk   boolean;
  v_pin     boolean;
  v_feed    boolean;
  v_school  boolean;
begin
  if a.profile_role <> 'guardian' or a.device_class = 'kiosk' then
    return v_out;
  end if;

  select count(*) into v_guards from app.profile
   where household_id = a.household_id and role = 'guardian' and auth_user_id is not null and active;
  select exists (select 1 from app.profile
                  where household_id = a.household_id and role = 'member' and active) into v_child;
  select exists (select 1 from app.device
                  where household_id = a.household_id and class = 'shared' and revoked_at is null) into v_tablet;
  select exists (select 1 from app.device
                  where household_id = a.household_id and class = 'kiosk' and revoked_at is null) into v_kiosk;
  select exists (select 1 from app.calendar_feed_token
                  where household_id = a.household_id and revoked_at is null) into v_feed;
  select exists (select 1 from app.school where household_id = a.household_id)
     and exists (select 1 from app.timetable where household_id = a.household_id) into v_school;
  select coalesce((select pin_hash is not null from app.profile where id = a.profile_id), false) into v_pin;

  if v_guards < 2 and not app.getting_started_dismissed(a.household_id, a.profile_id, 'invite_partner') then
    v_out := v_out || jsonb_build_array(jsonb_build_object(
      'item', 'invite_partner', 'done', false, 'scope', 'household'));
  end if;

  if v_child and not app.getting_started_dismissed(a.household_id, a.profile_id, 'connect_tablet') then
    v_out := v_out || jsonb_build_array(jsonb_build_object(
      'item', 'connect_tablet', 'done', v_tablet, 'scope', 'household'));
  end if;

  if not app.getting_started_dismissed(a.household_id, a.profile_id, 'wall_display') then
    v_out := v_out || jsonb_build_array(jsonb_build_object(
      'item', 'wall_display', 'done', v_kiosk, 'scope', 'household'));
  end if;

  if (v_tablet or v_kiosk) and not app.getting_started_dismissed(a.household_id, a.profile_id, 'set_pin') then
    v_out := v_out || jsonb_build_array(jsonb_build_object(
      'item', 'set_pin', 'done', v_pin, 'scope', 'profile'));
  end if;

  if not app.getting_started_dismissed(a.household_id, a.profile_id, 'subscribe_feed') then
    v_out := v_out || jsonb_build_array(jsonb_build_object(
      'item', 'subscribe_feed', 'done', v_feed, 'scope', 'household'));
  end if;

  if v_child and app.module_on(a.household_id, 'school')
     and not app.getting_started_dismissed(a.household_id, a.profile_id, 'school') then
    v_out := v_out || jsonb_build_array(jsonb_build_object(
      'item', 'school', 'done', v_school, 'scope', 'household'));
  end if;

  return v_out;
end $$;

-- ================================================================== the photo scan

-- As in 20261102120000_rate_limits.sql, plus the module.
create or replace function api.timetable_scan_claim() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := auth.uid();
begin
  if v_user is null or not app.device_ok() then
    raise exception 'WW-SCH-005 household device required' using errcode = '42501', hint = 'device_revoked';
  end if;
  -- A scan feeds the timetable import: nothing to read a picture for while the module is off.
  perform app.require_module('school');
  if (select count(*) from app.timetable_scan_attempt
       where auth_user_id = v_user and attempted_at > now() - interval '10 minutes') >= 10 then
    return jsonb_build_object('ok', false, 'reason', 'rate_limited');
  end if;
  delete from app.timetable_scan_attempt where attempted_at < now() - interval '1 day';
  insert into app.timetable_scan_attempt (auth_user_id) values (v_user);
  return jsonb_build_object('ok', true);
end $$;
