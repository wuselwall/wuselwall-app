-- The birthday list (specs/27 "The birthday list", FR-1.24, issue #338).
--
-- A member's birthday is a field on the profile and shows with the age ("Paul wird 8"). The
-- birthday of a grandmother or a friend was a yearly event, which knows no year: the family wrote
-- the age into the title and corrected it every year. The birthday list keeps such birthdays: a
-- name, a day and, when the family knows it, the year of birth. Its entries are birthdays, not
-- people of the household: no profile, no member, nothing to attend.
--
--   * app.birthday_entry: one birthday (name, 1 to 80 characters; month and day; an optional year
--     of birth; whether it counts down). Readable by every device of the household (RLS, grant select), written only by
--     the functions below.
--   * View api.birthday_entries.
--   * api.birthday_entry_save(actor, id, name, month, day, birth_year, countdown) creates (id null) or
--     changes one and answers {id}; the same name and day again answers the existing id, so a
--     retried save adds nothing. api.birthday_entry_delete(actor, id). Both audit and broadcast
--     the topic 'calendar'.
--   * Vorfreude: the setting rituals.countdown_birthday_list (household, off by default) says
--     whether the list's birthdays count down like a member's; an entry's countdown (true, false,
--     null for "as the family set it") comes before it. The app computes the countdowns.
--   * Who: an adult, on every device class (the wall with an adult acting, as for an event).
--   * 29 February is a valid day; where it shows in other years is the app's rule (1 March, as
--     for a member).
--   * The export carries the table.
--
-- Errors (hint in brackets):
--   WW-BDAY-001 birthday entry invalid (birthday_entry_invalid)  no name, too long, a day the
--                                                                month does not have, a year of
--                                                                birth before 1900 or in the
--                                                                future, more than 500 entries
--   42501 adults_only                                            the acting profile is a child
--   P0002 birthday_entry_not_found                               also for another household's id
--
-- api_version: unchanged. Additive: a table, a view, two functions and one catalogue row. An older app neither reads
-- nor writes any of it. api.server_info announces 'birthday-list'; an app on an older server hides
-- the entry points.

-- ================================================================== table

create table app.birthday_entry (
  id                    uuid primary key default gen_random_uuid(),
  household_id          uuid not null references app.household on delete cascade,
  name                  text not null check (length(btrim(name)) between 1 and 80),
  month                 int not null check (month between 1 and 12),
  day                   int not null check (day between 1 and 31),
  -- Null: the family does not know the year; the birthday shows without an age.
  birth_year            int check (birth_year >= 1900),
  -- Null: as rituals.countdown_birthday_list says.
  countdown             boolean,
  created_by_profile_id uuid references app.profile on delete set null,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);
create index birthday_entry_household_idx on app.birthday_entry (household_id, month, day);

alter table app.birthday_entry enable row level security;
alter table app.birthday_entry force row level security;

create policy birthday_entry_read on app.birthday_entry for select to authenticated
  using (household_id = app.jwt_household() and app.device_ok());
create policy owner_all on app.birthday_entry to postgres using (true) with check (true);

revoke all on app.birthday_entry from public, anon, authenticated;
grant select on app.birthday_entry to authenticated;

create view api.birthday_entries with (security_invoker = true) as
  select b.id, b.name, b.month, b.day, b.birth_year, b.countdown, b.created_by_profile_id, b.created_at,
         b.updated_at
    from app.birthday_entry b;

grant select on api.birthday_entries to authenticated;
revoke all on api.birthday_entries from anon;

-- ================================================================== writes

create function app.birthday_fail() returns void
language plpgsql immutable set search_path = '' as $$
begin
  raise exception 'WW-BDAY-001 birthday entry invalid'
    using errcode = '22023', hint = 'birthday_entry_invalid';
end $$;

-- The acting person of a write to the list: an adult. A child's phone holds a household session
-- too, and the list is the parents' to keep.
create function app.birthday_actor(p_actor uuid) returns app.actor_t
language plpgsql stable security definer set search_path = '' as $$
declare a app.actor_t := app.actor(p_actor);
begin
  if (select p.kind from app.profile p where p.id = a.profile_id) is distinct from 'adult' then
    raise exception 'adults only' using errcode = '42501', hint = 'adults_only';
  end if;
  return a;
end $$;

revoke all on function app.birthday_fail(), app.birthday_actor(uuid)
  from public, anon, authenticated;

-- Creates (p_id null) or changes one birthday. Answers {id}. p_countdown null: as the family set
-- it. The same name (trimmed, ignoring
-- case) on the same day answers the entry that is there and, when it knew no year, gives it
-- this one.
create function api.birthday_entry_save(p_actor uuid, p_id uuid, p_name text, p_month int,
                                        p_day int, p_birth_year int, p_countdown boolean)
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  a      app.actor_t := app.birthday_actor(p_actor);
  v_name text := btrim(coalesce(p_name, ''));
  v_old  app.birthday_entry;
  v_same app.birthday_entry;
  v_id   uuid;
begin
  -- 2000 is a leap year: 29 February passes, 30 February and 31 April do not.
  if length(v_name) not between 1 and 80
     or p_month is null or p_day is null or p_month not between 1 and 12 or p_day < 1
     or p_day > extract(day from (make_date(2000, p_month, 1) + interval '1 month - 1 day'))
     or p_birth_year < 1900
     or p_birth_year > extract(year from current_date) then
    perform app.birthday_fail();
  end if;

  if p_id is not null then
    select * into v_old from app.birthday_entry
     where id = p_id and household_id = a.household_id for update;
    if not found then
      raise exception 'birthday entry not found'
        using errcode = 'P0002', hint = 'birthday_entry_not_found';
    end if;
  end if;

  perform pg_advisory_xact_lock(hashtextextended('birthday:' || a.household_id::text, 0));
  select * into v_same from app.birthday_entry b
   where b.household_id = a.household_id and b.month = p_month and b.day = p_day
     and lower(b.name) = lower(v_name) and b.id is distinct from p_id
   limit 1;
  if v_same.id is not null then
    if p_id is not null then
      -- Changed into a birthday the list already has: one is enough.
      delete from app.birthday_entry where id = p_id;
      perform app.audit(a, 'birthday_entry', p_id, 'delete',
                        jsonb_build_object('name', v_old.name, 'month', v_old.month,
                                           'day', v_old.day, 'merged_into', v_same.id));
    end if;
    if v_same.birth_year is null and coalesce(p_birth_year, v_old.birth_year) is not null then
      update app.birthday_entry
         set birth_year = coalesce(p_birth_year, v_old.birth_year), updated_at = now()
       where id = v_same.id;
      perform app.audit(a, 'birthday_entry', v_same.id, 'update',
                        jsonb_build_object('name', v_same.name, 'month', v_same.month,
                                           'day', v_same.day,
                                           'birth_year', coalesce(p_birth_year, v_old.birth_year)));
    end if;
    perform app.broadcast(a.household_id, 'calendar');
    return jsonb_build_object('id', v_same.id);
  end if;

  if p_id is null then
    if (select count(*) from app.birthday_entry b where b.household_id = a.household_id) >= 500 then
      perform app.birthday_fail();
    end if;
    insert into app.birthday_entry (household_id, name, month, day, birth_year, countdown,
                                    created_by_profile_id)
    values (a.household_id, v_name, p_month, p_day, p_birth_year, p_countdown, a.profile_id)
    returning id into v_id;
    perform app.audit(a, 'birthday_entry', v_id, 'create',
                      jsonb_build_object('name', v_name, 'month', p_month, 'day', p_day,
                                         'birth_year', p_birth_year, 'countdown', p_countdown));
  else
    v_id := p_id;
    update app.birthday_entry
       set name = v_name, month = p_month, day = p_day, birth_year = p_birth_year,
           countdown = p_countdown, updated_at = now()
     where id = p_id;
    perform app.audit(a, 'birthday_entry', v_id, 'update',
                      jsonb_build_object('name', v_name, 'month', p_month, 'day', p_day,
                                         'birth_year', p_birth_year, 'countdown', p_countdown));
  end if;
  perform app.broadcast(a.household_id, 'calendar');
  return jsonb_build_object('id', v_id);
end $$;

create function api.birthday_entry_delete(p_actor uuid, p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  a app.actor_t := app.birthday_actor(p_actor);
  v app.birthday_entry;
begin
  select * into v from app.birthday_entry
   where id = p_id and household_id = a.household_id for update;
  if not found then
    raise exception 'birthday entry not found'
      using errcode = 'P0002', hint = 'birthday_entry_not_found';
  end if;
  delete from app.birthday_entry where id = p_id;
  perform app.audit(a, 'birthday_entry', p_id, 'delete',
                    jsonb_build_object('name', v.name, 'month', v.month, 'day', v.day,
                                       'birth_year', v.birth_year));
  perform app.broadcast(a.household_id, 'calendar');
end $$;

revoke all on function api.birthday_entry_save(uuid, uuid, text, int, int, int, boolean),
  api.birthday_entry_delete(uuid, uuid) from public, anon;
grant execute on function api.birthday_entry_save(uuid, uuid, text, int, int, int, boolean),
  api.birthday_entry_delete(uuid, uuid) to authenticated;

-- ================================================================== setting

-- Off by default: a list of forty birthdays would crowd out what the children look forward to.
-- A family switches it on for all, or marks the grandmother alone.
insert into app.setting_definition (key, scope, type, default_value, constraints, self_service, since_migration) values
  ('rituals.countdown_birthday_list', 'household', 'boolean', 'false', '{}', false, '20261129110000');

-- ================================================================== export

-- After the calendar's tables and the usual week.
insert into app.export_table (name, position, omit, keep) values
  ('birthday_entry', 95, '{}', null);

-- ================================================================== announce

-- As in 20261117100000_pack_items.sql, plus 'birthday-list'.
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
      'shopping-start', 'event-reminder', 'services', 'trips', 'pack-items', 'birthday-list'
    )
  );
$$;
