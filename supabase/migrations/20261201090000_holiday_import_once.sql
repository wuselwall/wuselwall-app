-- Ferien imported once (ADR-024, issue #333).
--
-- 20261130130000_holidays_core.sql added the household's import of Ferien
-- (api.household_holiday_import), which stores a feed row once for every school
-- (school_id null) and never brings a row the household already has for any school. The older
-- import for one school did not look at those rows: api.holiday_import and its preview
-- (20261014120000_regions_holidays.sql, 20261019100000_region_codes_umlauts.sql) counted a feed
-- row as imported only when this school had it, so importing for a school after the household's
-- import brought the same Ferien a second time.
--
--   * api.holiday_import_preview marks a feed row the household has for every school as
--     already imported.
--   * api.holiday_import skips it.
--
-- Nothing else changes: a holiday another school has is still imported for this school, public
-- holidays are still stored once without a school, and the checks, names and audit are those of
-- the functions they replace. Both are otherwise copied unchanged.
-- api_version: unchanged (same signatures; a second copy of the same Ferien is no longer made).
-- Portable: plain functions, no superuser right.

create or replace function api.holiday_import_preview(p_actor uuid, p_school_id uuid, p_region text, p_from date, p_to date)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  a         app.actor_t := app.actor(p_actor);
  c_region  constant text := '^[A-Z]{2}(-[A-Z0-9ÄÖÜ]{1,6}){1,4}$';
  v_out     jsonb;
begin
  if p_school_id is not null
     and not exists (select 1 from app.school s where s.id = p_school_id and s.household_id = a.household_id) then
    raise exception 'school not found' using errcode = 'P0002', hint = 'school_not_found';
  end if;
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
           -- For this school, or for every school by the household's import.
           'already_imported', exists (select 1 from app.school_holiday h
                where h.household_id = a.household_id and h.feed_id = f.id
                  and (f.kind = 'public' or h.school_id = p_school_id or h.school_id is null)),
           -- Manual rows (no feed id) for this school or for every school that overlap the dates.
           'overlaps_existing', exists (select 1 from app.school_holiday m
                where m.household_id = a.household_id and m.feed_id is null
                  and (m.school_id is null or m.school_id = p_school_id)
                  and m.starts_on <= f.ends_on and m.ends_on >= f.starts_on)
         ) order by f.starts_on, f.id), '[]'::jsonb)
    into v_out
    from app.holiday_feed f
   where app.region_covers(p_region, f.country, f.nationwide, f.subdivisions)
     and f.starts_on <= p_to and f.ends_on >= p_from
     and (f.kind = 'public' or p_school_id is not null);

  return v_out;
end $$;

-- Imports feed rows into the household. Public holidays are stored without a school; school
-- holidays for p_school_id. A row already imported (same feed id, same school or every school)
-- is skipped, so a second call inserts nothing. Unknown feed ids are ignored. Returns the number
-- inserted.
create or replace function api.holiday_import(p_actor uuid, p_school_id uuid, p_feed_ids text[], p_lang text)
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
  if p_school_id is not null
     and not exists (select 1 from app.school s where s.id = p_school_id and s.household_id = a.household_id) then
    raise exception 'school not found' using errcode = 'P0002', hint = 'school_not_found';
  end if;

  for f in select * from app.holiday_feed
            where id = any(coalesce(p_feed_ids, '{}')) order by starts_on, id loop
    if f.kind = 'school' and p_school_id is null then
      raise exception 'WW-SCH-001 school invalid' using errcode = '22023', hint = 'school_required';
    end if;
    -- Already there for this school, or for every school by the household's import.
    if exists (select 1 from app.school_holiday h
                where h.household_id = a.household_id and h.feed_id = f.id
                  and (f.kind = 'public' or h.school_id = p_school_id or h.school_id is null)) then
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
    values (a.household_id, case when f.kind = 'public' then null else p_school_id end, v_name,
            f.starts_on, f.ends_on, case when f.kind = 'public' then 'public_holiday' else 'holiday' end,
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
