-- Ferien for the whole family, imported by the family's region (ADR-024, issue #333).
--
-- Holidays are core: app.school_holiday is not under any module's switch, and
-- api.school_holiday_save and api.school_holiday_delete work while the Stundenplan is off
-- (20261130113000_module_school.sql). The import of school holidays (Ferien) by region did not:
-- api.holiday_import refuses a school holiday without a school (hint school_required), and while
-- the Stundenplan is off the household's devices read no school to name. A family without the
-- Stundenplan, or without a school, could enter Ferien by hand but not take them from its region.
--
--   * api.household_holiday_import_preview(p_actor, p_region, p_from, p_to): what the import
--     would bring for the whole household, school holidays included. As
--     api.holiday_import_preview (20261019100000_region_codes_umlauts.sql) without a school, with
--     two differences: school holidays are listed, and a feed row counts as already imported
--     when the household has it for any school or for every school, so the household's import
--     never brings a holiday twice. A manual row of any school that overlaps is flagged.
--   * api.household_holiday_import(p_actor, p_feed_ids, p_lang): imports them for every school
--     of the household (school_id null), with the same rules of who may as api.holiday_import
--     (a guardian, not a kiosk) and the same names. A row the household already has is skipped.
--   * api.server_info announces 'household-holidays'; an app on an older server offers the
--     import only on the Stundenplan's page, for one school.
--
-- The existing functions are unchanged: an app of the previous release keeps importing for one
-- school. api_version: unchanged (two new functions, nothing removed or changed).
-- Portable: plain functions, no superuser right.

create function api.household_holiday_import_preview(p_actor uuid, p_region text, p_from date, p_to date)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  a         app.actor_t := app.actor(p_actor);
  c_region  constant text := '^[A-Z]{2}(-[A-Z0-9ÄÖÜ]{1,6}){1,4}$';
  v_out     jsonb;
begin
  if p_region is null or p_region !~ c_region then
    raise exception 'WW-SCH-001 school invalid' using errcode = '22023', hint = 'invalid_region';
  end if;
  if p_from is null or p_to is null or p_to < p_from then
    raise exception 'WW-SCH-001 school invalid' using errcode = '22023', hint = 'school_invalid';
  end if;
  if p_to - p_from > 800 then
    raise exception 'WW-SCH-001 school invalid' using errcode = '22023', hint = 'window_too_large';
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
           'feed_id', f.id,
           'kind', case when f.kind = 'public' then 'public_holiday' else 'holiday' end,
           'names', f.names,
           'starts_on', f.starts_on,
           'ends_on', f.ends_on,
           -- For one school or for every school: the household has it either way.
           'already_imported', exists (select 1 from app.school_holiday h
                where h.household_id = a.household_id and h.feed_id = f.id),
           -- Manual rows (no feed id) of any school, or of every school, that overlap the dates.
           'overlaps_existing', exists (select 1 from app.school_holiday m
                where m.household_id = a.household_id and m.feed_id is null
                  and m.starts_on <= f.ends_on and m.ends_on >= f.starts_on)
         ) order by f.starts_on, f.id), '[]'::jsonb)
    into v_out
    from app.holiday_feed f
   where app.region_covers(p_region, f.country, f.nationwide, f.subdivisions)
     and f.starts_on <= p_to and f.ends_on >= p_from;

  return v_out;
end $$;

create function api.household_holiday_import(p_actor uuid, p_feed_ids text[], p_lang text)
returns integer language plpgsql security definer set search_path = '' as $$
declare
  a      app.actor_t := app.actor(p_actor);
  f      app.holiday_feed;
  v_name text;
  v_id   uuid;
  v_n    int := 0;
begin
  if a.device_class = 'kiosk' then
    raise exception 'not allowed on a kiosk' using errcode = '42501', hint = 'kiosk_forbidden';
  end if;
  perform app.require_guardian(a);

  for f in select * from app.holiday_feed
            where id = any(coalesce(p_feed_ids, '{}')) order by starts_on, id loop
    if exists (select 1 from app.school_holiday h
                where h.household_id = a.household_id and h.feed_id = f.id) then
      continue;
    end if;

    -- The household's language, else German, else any name the feed has.
    v_name := left(nullif(btrim(coalesce(
                f.names ->> lower(split_part(coalesce(p_lang, ''), '-', 1)),
                f.names ->> 'de',
                (select e.value from jsonb_each_text(f.names) e
                  where nullif(btrim(e.value), '') is not null limit 1))), ''), 80);
    if v_name is null then
      continue;
    end if;

    insert into app.school_holiday (household_id, school_id, name, starts_on, ends_on, kind, source, source_url, feed_id)
    values (a.household_id, null, v_name, f.starts_on, f.ends_on,
            case when f.kind = 'public' then 'public_holiday' else 'holiday' end,
            'imported', 'https://openholidaysapi.org', f.id)
    returning id into v_id;

    perform app.audit(a, 'school_holiday', v_id, 'create', jsonb_build_object(
      'name', v_name, 'starts_on', f.starts_on, 'ends_on', f.ends_on, 'feed_id', f.id));
    v_n := v_n + 1;
  end loop;

  if v_n > 0 then
    perform app.broadcast(a.household_id, 'school');
  end if;
  return v_n;
end $$;

revoke all on function api.household_holiday_import_preview(uuid, text, date, date),
  api.household_holiday_import(uuid, text[], text) from public, anon;
grant execute on function api.household_holiday_import_preview(uuid, text, date, date),
  api.household_holiday_import(uuid, text[], text) to authenticated;

-- ================================================================== announce

-- As in 20261130100000_modules.sql, plus 'household-holidays'.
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
      'modules', 'household-holidays'
    )
  );
$$;
