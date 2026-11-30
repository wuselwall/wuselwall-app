-- Pocket money (specs/31, issue #346): an account per child, held by the parents.
--
-- A module in the sense of ADR-024, born behind its switch: `module.pocket_money` is OFF by
-- default, also for every family that exists already (a module that arrives later starts off).
-- Nothing of it is linked to Ämtli: no points become money and no money becomes points (Q6).
-- No real money moves: the balance is what the parents owe the child.
--
--   * app.allowance_rule: one rule per child (amount, weekly on a weekday or monthly on a day
--     1–28 or the last day, a start date, paused or not). booked_through is the last day up to
--     which the rule is settled: its due days up to there are booked, or were skipped while the
--     rule was paused or the module was off.
--   * app.money_transaction: the ledger, append-only like app.point_transaction. A balance is
--     the sum of a child's rows; there is no balance column anywhere. The unique key
--     (household, source_type, source_id) makes every booking idempotent: an allowance is
--     ('allowance', '<rule>:<day>'), a guardian's booking ('booking', <the client's key>), an
--     opening balance ('opening', <the child>) so there is one per child, a payout on request
--     ('request', <the request>).
--   * app.money_request: a child asks for a payout; at most one open request per child.
--   * app.savings_goal: one open goal per child; reached_at is set once, by the booking that
--     first takes the balance to the price (or at once when it is there already).
--   All four: RLS enabled and forced, under the switch (app.module_guard), no grant to any device
--   role. Reads go through the two functions below, never a view: a child must never read a
--   sibling's account, and a view cannot know who is acting.
--
-- Reads (security definer, both answer an empty result while the module is off):
--   api.pocket_money(actor)                          every active child for an adult (a guardian
--     or another adult, read-only), only itself for a child; on a kiosk, and on a shared device
--     with nobody acting, nothing unless pocket_money.on_wall, then each child's goal without
--     any amount.
--   api.pocket_money_history(actor, profile, before, limit)   one child's bookings, newest first,
--     paged by the id of the last row seen; the same audience (a child only its own; the wall none).
-- Writes (each: app.actor, app.require_module('pocket_money'), app.audit, broadcast 'pocket_money';
-- none on a kiosk):
--   api.allowance_save(actor, rule), api.allowance_pause(actor, profile, paused)     a guardian
--   api.pocket_money_book(actor, booking)    a guardian: opening, gift, payout, purchase, adjustment
--   api.pocket_money_request(actor, amount, note), api.pocket_money_withdraw(actor)  the child itself
--   api.pocket_money_decide(actor, request, approve, reason)     a guardian (the step-up of
--     api.reward_decide: no kiosk, app.require_guardian, so the PIN window on a shared device);
--     approving books the payout in the same transaction
--   api.savings_goal_save(actor, goal), api.savings_goal_close(actor, profile)   the child for
--     itself, or a guardian for any child
--   A payout, a purchase, a request and its approval may not take the balance below zero unless
--   pocket_money.allow_advance is on. An adjustment may (it corrects a mistake) and needs a note.
--
-- The allowance: app.pocket_money_book_due(today) books every due day of every rule in the
-- households that have the module on and are not deleted, each in its own time zone, catching up
-- every day missed since booked_through (a server that was off books each missed day once). A
-- paused rule books nothing and is settled up to today as it is, so it never catches up its
-- paused time; switching the module on again settles every rule up to yesterday, so the time it
-- was off is not caught up either. The pg_cron job `wuselwall-pocket-money` (00:30 UTC, in
-- infra/jobs/schedule.sql beside the other four) calls it as the database owner;
-- api.pocket_money_nightly() is the same for the service role (infra/cron/pocket-money.sh, for a
-- server that schedules its jobs from the host instead).
--
-- Notices (app.notices_for): `money_request` for a guardian (PIN window on a shared device) whose
-- notify.pocket_money_request is on, one per open request; `money_decided` for the child, its
-- latest decided request (approved or declined, within 14 days) until dismissed. None while the
-- module is off, none on a kiosk.
--
-- Settings: module.pocket_money (off), pocket_money.currency (CHF, EUR, GBP, USD; EUR, or the
-- country's default through app.setting_country_default: CHF for CH and LI, GBP for GB, USD for
-- US), pocket_money.allow_advance (off), pocket_money.on_wall (off), and per member, self-service,
-- notify.pocket_money_request and notify.pocket_money_booked (on). The currency is fixed by the
-- household's first booking: the booking writes the effective currency as the household's value,
-- and a trigger on app.household_setting refuses to change it (set or reset) while a booking exists.
--
-- Errors (hint in brackets):
--   WW-MONEY-001 pocket money value invalid (money_invalid)       an amount, cadence, day, date,
--                                                                 note, title, picture or key
--   WW-MONEY-002 not a child of the household (money_not_child)   also another household's child
--   WW-MONEY-003 balance insufficient (money_balance_insufficient)
--   WW-MONEY-004 opening balance booked already (money_opening_exists)
--   WW-MONEY-005 booking key used for another booking (money_key_reused)
--   WW-MONEY-006 a request is open already (money_request_open)
--   WW-MONEY-007 request not found (money_request_not_found, P0002)   also another household's
--   WW-MONEY-008 request not open (money_request_not_open)
--   WW-MONEY-009 a reason is required (money_reason_required)      declining without one
--   WW-MONEY-010 no open goal (money_goal_not_found, P0002)
--   WW-MONEY-011 currency fixed by the first booking (money_currency_locked)
--   WW-MONEY-012 not your account (money_not_yours, 42501)         a child for another child, an
--                                                                 adult asking as a child
--   WW-MONEY-013 no allowance rule (money_rule_not_found, P0002)
--   and the core ones: WW-MOD-001 (module_off), guardian_required, kiosk_forbidden,
--   actor_required, device_revoked. SQLSTATE 22023 where not named.
--
-- api_version: unchanged. Additive: four tables, functions, six settings, two notice kinds. An
-- older app knows none of it and sees the switch under Advanced. api.server_info announces
-- 'pocket-money'. Portable: plain tables, triggers and functions, no superuser right.

-- ================================================================== settings

insert into app.setting_definition (key, scope, type, default_value, constraints, self_service, since_migration) values
  ('module.pocket_money',          'household', 'boolean', 'false', '{}', false, '20261201100000'),
  ('pocket_money.currency',        'household', 'enum',    '"EUR"', '{"values":["CHF","EUR","GBP","USD"]}', false, '20261201100000'),
  ('pocket_money.allow_advance',   'household', 'boolean', 'false', '{}', false, '20261201100000'),
  ('pocket_money.on_wall',         'household', 'boolean', 'false', '{}', false, '20261201100000'),
  ('notify.pocket_money_request',  'member',    'boolean', 'true',  '{}', true,  '20261201100000'),
  ('notify.pocket_money_booked',   'member',    'boolean', 'true',  '{}', true,  '20261201100000');

-- The currency follows the household's country until the first booking fixes it.
insert into app.setting_country_default (key, country, value) values
  ('pocket_money.currency', 'CH', '"CHF"'),
  ('pocket_money.currency', 'LI', '"CHF"'),
  ('pocket_money.currency', 'GB', '"GBP"'),
  ('pocket_money.currency', 'US', '"USD"');

-- ================================================================== tables

create table app.allowance_rule (
  id                    uuid primary key default gen_random_uuid(),
  household_id          uuid not null references app.household on delete cascade,
  profile_id            uuid not null references app.profile on delete cascade,
  amount_minor          int not null check (amount_minor between 1 and 100000000),
  cadence               text not null check (cadence in ('weekly', 'monthly')),
  -- ISO weekday, 1 = Monday, for a weekly rule.
  weekday               int check (weekday between 1 and 7),
  -- Day of the month for a monthly rule; month_last for the month's last day instead.
  month_day             int check (month_day between 1 and 28),
  month_last            boolean not null default false,
  starts_on             date not null,
  paused                boolean not null default false,
  -- Settled up to and including this day (booked, or skipped while paused or off); null before
  -- the first run.
  booked_through        date,
  created_by_profile_id uuid references app.profile on delete set null,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now(),
  constraint allowance_rule_one_per_child unique (profile_id),
  check (case cadence
           when 'weekly' then weekday is not null and month_day is null and not month_last
           else weekday is null and ((month_day is null) = month_last) end)
);
create index allowance_rule_household_idx on app.allowance_rule (household_id);

-- Append-only. Positive amounts give the child money, negative ones take it.
create table app.money_transaction (
  id                    uuid primary key default gen_random_uuid(),
  household_id          uuid not null references app.household on delete cascade,
  -- A member's account goes with the member.
  profile_id            uuid not null references app.profile on delete cascade,
  amount_minor          int not null check (amount_minor <> 0 and amount_minor between -100000000 and 100000000),
  reason                text not null check (reason in ('opening', 'allowance', 'gift', 'payout', 'purchase', 'adjustment')),
  note                  text check (note is null or length(btrim(note)) between 1 and 80),
  source_type           text not null check (source_type in ('opening', 'allowance', 'booking', 'request')),
  source_id             text not null check (length(source_id) between 1 and 80),
  booked_on             date not null,
  created_by_profile_id uuid references app.profile on delete set null,
  created_at            timestamptz not null default now()
);
create unique index money_transaction_source on app.money_transaction (household_id, source_type, source_id);
create index money_transaction_household_id_id_idx on app.money_transaction (household_id, id);
create index money_transaction_profile_idx on app.money_transaction (profile_id, booked_on desc, created_at desc, id desc);

create table app.money_request (
  id                    uuid primary key default gen_random_uuid(),
  household_id          uuid not null references app.household on delete cascade,
  profile_id            uuid not null references app.profile on delete cascade,
  amount_minor          int not null check (amount_minor between 1 and 100000000),
  note                  text check (note is null or length(btrim(note)) between 1 and 80),
  status                text not null default 'requested'
                          check (status in ('requested', 'approved', 'declined', 'withdrawn')),
  requested_at          timestamptz not null default now(),
  decided_by_profile_id uuid references app.profile on delete set null,
  decided_at            timestamptz,
  reason                text check (reason is null or length(btrim(reason)) between 1 and 120),
  check (status <> 'declined' or reason is not null),
  check ((status = 'requested') = (decided_at is null))
);
create unique index money_request_one_open on app.money_request (profile_id) where status = 'requested';
create index money_request_household_idx on app.money_request (household_id, status);

create table app.savings_goal (
  id                    uuid primary key default gen_random_uuid(),
  household_id          uuid not null references app.household on delete cascade,
  profile_id            uuid not null references app.profile on delete cascade,
  title                 text not null check (length(btrim(title)) between 1 and 60),
  price_minor           int not null check (price_minor between 1 and 100000000),
  -- A picture of the event picture set, the same key events use.
  icon_key              text check (icon_key is null or icon_key ~ '^[a-z0-9_]{1,40}$'),
  reached_at            timestamptz,
  closed_at             timestamptz,
  created_by_profile_id uuid references app.profile on delete set null,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);
create unique index savings_goal_one_open on app.savings_goal (profile_id) where closed_at is null;
create index savings_goal_household_idx on app.savings_goal (household_id);

alter table app.allowance_rule    enable row level security;
alter table app.money_transaction enable row level security;
alter table app.money_request     enable row level security;
alter table app.savings_goal      enable row level security;
alter table app.allowance_rule    force row level security;
alter table app.money_transaction force row level security;
alter table app.money_request     force row level security;
alter table app.savings_goal      force row level security;

-- Only the owner (the functions below, the export, the job) reads and writes them.
create policy owner_all on app.allowance_rule    to postgres using (true) with check (true);
create policy owner_all on app.money_transaction to postgres using (true) with check (true);
create policy owner_all on app.money_request     to postgres using (true) with check (true);
create policy owner_all on app.savings_goal      to postgres using (true) with check (true);

revoke all on app.allowance_rule, app.money_transaction, app.money_request, app.savings_goal
  from public, anon, authenticated, service_role;

-- The ledger is append-only: no device role holds update or delete (above), and an update is
-- refused for the owner too, except the one a member's removal causes (created_by set to null by
-- the foreign key, from inside another trigger). Deletes are not trapped, so deleting a member or
-- a household takes the rows along.
create function app.money_transaction_append_only() returns trigger
language plpgsql set search_path = '' as $$
begin
  if pg_trigger_depth() > 1
     and (to_jsonb(new) - 'created_by_profile_id') = (to_jsonb(old) - 'created_by_profile_id') then
    return new;
  end if;
  raise exception 'pocket money ledger is append-only' using errcode = '42501', hint = 'ledger_append_only';
end $$;

create trigger money_transaction_append_only before update on app.money_transaction
  for each row execute function app.money_transaction_append_only();

-- ================================================================== the switch

select app.module_guard('app.allowance_rule', 'pocket_money');
select app.module_guard('app.money_transaction', 'pocket_money');
select app.module_guard('app.money_request', 'pocket_money');
select app.module_guard('app.savings_goal', 'pocket_money');

-- ================================================================== internals

create function app.money_raise(p_hint text) returns void
language plpgsql set search_path = '' as $$
begin
  case p_hint
    when 'money_invalid' then
      raise exception 'WW-MONEY-001 pocket money value invalid' using errcode = '22023', hint = p_hint;
    when 'money_not_child' then
      raise exception 'WW-MONEY-002 not a child of the household' using errcode = '22023', hint = p_hint;
    when 'money_balance_insufficient' then
      raise exception 'WW-MONEY-003 balance insufficient' using errcode = '22023', hint = p_hint;
    when 'money_opening_exists' then
      raise exception 'WW-MONEY-004 opening balance booked already' using errcode = '22023', hint = p_hint;
    when 'money_key_reused' then
      raise exception 'WW-MONEY-005 booking key used for another booking' using errcode = '22023', hint = p_hint;
    when 'money_request_open' then
      raise exception 'WW-MONEY-006 a request is open already' using errcode = '22023', hint = p_hint;
    when 'money_request_not_found' then
      raise exception 'WW-MONEY-007 request not found' using errcode = 'P0002', hint = p_hint;
    when 'money_request_not_open' then
      raise exception 'WW-MONEY-008 request not open' using errcode = '22023', hint = p_hint;
    when 'money_reason_required' then
      raise exception 'WW-MONEY-009 a reason is required' using errcode = '22023', hint = p_hint;
    when 'money_goal_not_found' then
      raise exception 'WW-MONEY-010 no open goal' using errcode = 'P0002', hint = p_hint;
    when 'money_currency_locked' then
      raise exception 'WW-MONEY-011 currency fixed by the first booking' using errcode = '22023', hint = p_hint;
    when 'money_not_yours' then
      raise exception 'WW-MONEY-012 not your account' using errcode = '42501', hint = p_hint;
    when 'money_rule_not_found' then
      raise exception 'WW-MONEY-013 no allowance rule' using errcode = 'P0002', hint = p_hint;
    else
      raise exception 'unknown pocket money error %', p_hint;
  end case;
end $$;

-- "Today" in the household's own time zone.
create function app.money_today(p_household uuid) returns date
language sql stable set search_path = '' as $$
  select (now() at time zone h.timezone)::date from app.household h where h.id = p_household
$$;

create function app.money_balance(p_profile uuid) returns bigint
language sql stable set search_path = '' as $$
  select coalesce(sum(t.amount_minor), 0)::bigint from app.money_transaction t where t.profile_id = p_profile
$$;

create function app.money_currency(p_household uuid) returns text
language sql stable set search_path = '' as $$
  select app.setting_value(p_household, 'pocket_money.currency') #>> '{}'
$$;

-- An integer amount from JSON: 1 to 100000000, or with p_signed also the negatives (not 0).
create function app.money_amount(p_value jsonb, p_signed boolean default false) returns int
language plpgsql immutable set search_path = '' as $$
declare v numeric;
begin
  if jsonb_typeof(p_value) is distinct from 'number' then
    perform app.money_raise('money_invalid');
  end if;
  v := (p_value #>> '{}')::numeric;
  if v <> trunc(v) or abs(v) not between 1 and 100000000 or (v < 0 and not p_signed) then
    perform app.money_raise('money_invalid');
  end if;
  return v::int;
end $$;

-- An optional short text: null or blank is null, else trimmed and 1..p_max characters.
create function app.money_text(p_value jsonb, p_max int) returns text
language plpgsql immutable set search_path = '' as $$
declare v text;
begin
  if p_value is null or jsonb_typeof(p_value) = 'null' then
    return null;
  end if;
  if jsonb_typeof(p_value) <> 'string' then
    perform app.money_raise('money_invalid');
  end if;
  v := nullif(btrim(p_value #>> '{}'), '');
  if length(v) > p_max then
    perform app.money_raise('money_invalid');
  end if;
  return v;
end $$;

-- p_profile must be an active child of the actor's household.
create function app.money_child(a app.actor_t, p_profile uuid) returns void
language plpgsql stable set search_path = '' as $$
begin
  if p_profile is null or not exists (
       select 1 from app.profile p
        where p.id = p_profile and p.household_id = a.household_id and p.active and p.kind = 'child') then
    perform app.money_raise('money_not_child');
  end if;
end $$;

-- The child itself, or a guardian for any child (the savings goal).
create function app.money_self_or_guardian(a app.actor_t, p_profile uuid) returns void
language plpgsql stable set search_path = '' as $$
begin
  perform app.money_child(a, p_profile);
  if p_profile = a.profile_id then
    return;
  end if;
  if (select p.kind from app.profile p where p.id = a.profile_id) = 'child' then
    perform app.money_raise('money_not_yours');
  end if;
  perform app.require_guardian(a);
end $$;

-- Locks the child's account and refuses a debit of p_amount (positive) that would take the
-- balance below zero, unless the household allows advances.
create function app.money_check_debit(p_household uuid, p_profile uuid, p_amount int) returns void
language plpgsql set search_path = '' as $$
begin
  perform 1 from app.profile where id = p_profile for update;
  if app.setting_value(p_household, 'pocket_money.allow_advance') is distinct from 'true'::jsonb
     and app.money_balance(p_profile) - p_amount < 0 then
    perform app.money_raise('money_balance_insufficient');
  end if;
end $$;

-- An open goal is reached once: the first time the balance is at its price.
create function app.money_goal_check(p_profile uuid) returns int
language plpgsql set search_path = '' as $$
declare v_n int;
begin
  update app.savings_goal g set reached_at = now(), updated_at = now()
   where g.profile_id = p_profile and g.closed_at is null and g.reached_at is null
     and g.price_minor <= app.money_balance(p_profile);
  get diagnostics v_n = row_count;
  return v_n;
end $$;

-- Books one row; answers its id, or null when the source was booked already. The household's
-- currency is written as its own value on the way, so the first booking fixes it.
create function app.money_book(p_household uuid, p_profile uuid, p_amount int, p_reason text, p_note text,
                               p_source_type text, p_source_id text, p_booked_on date, p_by uuid)
returns uuid language plpgsql set search_path = '' as $$
declare v_id uuid;
begin
  insert into app.household_setting (household_id, key, value)
  values (p_household, 'pocket_money.currency', app.setting_value(p_household, 'pocket_money.currency'))
  on conflict on constraint household_setting_scope_key do nothing;

  insert into app.money_transaction (household_id, profile_id, amount_minor, reason, note, source_type,
                                     source_id, booked_on, created_by_profile_id)
  values (p_household, p_profile, p_amount, p_reason, p_note, p_source_type, p_source_id, p_booked_on, p_by)
  on conflict (household_id, source_type, source_id) do nothing
  returning id into v_id;
  if v_id is not null then
    perform app.money_goal_check(p_profile);
  end if;
  return v_id;
end $$;

-- The due days of a rule after p_after up to and including p_through.
create function app.allowance_due_days(r app.allowance_rule, p_after date, p_through date) returns setof date
language sql stable set search_path = '' as $$
  select d::date
    from generate_series((greatest(p_after, r.starts_on - 1) + 1)::timestamp, p_through::timestamp,
                         interval '1 day') d
   where case r.cadence
           when 'weekly' then extract(isodow from d)::int = r.weekday
           when 'monthly' then case when r.month_last then extract(day from d + interval '1 day')::int = 1
                                    else extract(day from d)::int = r.month_day end
         end
$$;

-- The next day a rule will book, or null while paused.
create function app.allowance_next_on(r app.allowance_rule) returns date
language sql stable set search_path = '' as $$
  select case when r.paused then null else
    (select min(d) from app.allowance_due_days(r, coalesce(r.booked_through, r.starts_on - 1),
                                               greatest(coalesce(r.booked_through, r.starts_on - 1),
                                                        r.starts_on - 1) + 62) d) end
$$;

-- Settles a rule up to and including p_through: books each due day once (a paused rule books
-- nothing) and moves booked_through on. Answers how many rows it booked.
create function app.allowance_settle(p_rule uuid, p_through date) returns int
language plpgsql set search_path = '' as $$
declare
  r      app.allowance_rule;
  v_day  date;
  v_n    int := 0;
begin
  select * into r from app.allowance_rule where id = p_rule for update;
  if not found or p_through is null or p_through <= coalesce(r.booked_through, r.starts_on - 1) then
    return 0;
  end if;
  if not r.paused then
    for v_day in select d from app.allowance_due_days(r, coalesce(r.booked_through, r.starts_on - 1), p_through) d
                  order by d loop
      if app.money_book(r.household_id, r.profile_id, r.amount_minor, 'allowance', null, 'allowance',
                        r.id::text || ':' || v_day::text, v_day, null) is not null then
        v_n := v_n + 1;
      end if;
    end loop;
  end if;
  update app.allowance_rule set booked_through = p_through where id = r.id;
  return v_n;
end $$;

-- The rule as the app reads it.
create function app.allowance_json(r app.allowance_rule) returns jsonb
language sql stable set search_path = '' as $$
  select case when r.id is null then null else jsonb_build_object(
    'id', r.id, 'amount_minor', r.amount_minor, 'cadence', r.cadence, 'weekday', r.weekday,
    'month_day', case when r.month_last then to_jsonb('last'::text) else to_jsonb(r.month_day) end,
    'starts_on', r.starts_on, 'paused', r.paused, 'next_on', app.allowance_next_on(r)) end
$$;

-- One child's account for an adult or the child itself.
create function app.money_account_json(p_household uuid, p_profile uuid) returns jsonb
language sql stable set search_path = '' as $$
  with b as (select app.money_balance(p_profile) as balance)
  select jsonb_build_object(
    'profile_id', p_profile,
    'balance_minor', b.balance,
    'currency', app.money_currency(p_household),
    'rule', (select app.allowance_json(r) from app.allowance_rule r where r.profile_id = p_profile),
    'goal', (select jsonb_build_object(
                'id', g.id, 'title', g.title, 'price_minor', g.price_minor, 'icon_key', g.icon_key,
                'reached_at', g.reached_at,
                'progress_permille', least(1000, greatest(0, b.balance * 1000 / g.price_minor)),
                'remaining_minor', greatest(0, g.price_minor - b.balance))
               from app.savings_goal g where g.profile_id = p_profile and g.closed_at is null),
    'request', (select jsonb_build_object('id', q.id, 'amount_minor', q.amount_minor, 'note', q.note,
                                          'requested_at', q.requested_at)
                  from app.money_request q where q.profile_id = p_profile and q.status = 'requested'))
  from b
$$;

-- Who reads: 'wall' (a kiosk, or a shared device with nobody acting), else the actor. Raises
-- as app.actor does for a revoked device or a deleted household.
create function app.money_reader(p_actor uuid, out mode text, out a app.actor_t)
language plpgsql stable security definer set search_path = '' as $$
declare v_dev app.device;
begin
  if exists (select 1 from app.household h where h.id = app.jwt_household() and h.deleted_at is not null) then
    raise exception 'household deleted' using errcode = '42501', hint = 'household_deleted';
  end if;
  select * into v_dev from app.device where id = app.jwt_device() and household_id = app.jwt_household();
  if not found or v_dev.revoked_at is not null then
    raise exception 'device not usable' using errcode = '42501', hint = 'device_revoked';
  end if;
  if v_dev.class = 'kiosk' or (v_dev.class = 'shared' and p_actor is null) then
    mode := 'wall';
    a := row(v_dev.household_id, null, null, v_dev.id, v_dev.class, 'ui', null, null)::app.actor_t;
    return;
  end if;
  a := app.actor(p_actor);
  mode := case when (select p.kind from app.profile p where p.id = a.profile_id) = 'child' then 'self' else 'all' end;
end $$;

-- ================================================================== reads

create function api.pocket_money(p_actor uuid default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  r record;
begin
  select * into r from app.money_reader(p_actor);
  if not app.module_on((r.a).household_id, 'pocket_money') then
    return '[]'::jsonb;
  end if;

  if r.mode = 'wall' then
    if app.setting_value((r.a).household_id, 'pocket_money.on_wall') is distinct from 'true'::jsonb then
      return '[]'::jsonb;
    end if;
    -- The goal's bar, never an amount: amounts on a kitchen wall are read by every visitor.
    return coalesce((
      select jsonb_agg(jsonb_build_object(
               'profile_id', p.id,
               'goal', (select jsonb_build_object(
                          'title', g.title, 'icon_key', g.icon_key,
                          'progress_permille', least(1000, greatest(0, app.money_balance(p.id) * 1000 / g.price_minor)))
                          from app.savings_goal g where g.profile_id = p.id and g.closed_at is null))
               order by p.sort_order, p.created_at, p.id)
        from app.profile p
       where p.household_id = (r.a).household_id and p.active and p.kind = 'child'), '[]'::jsonb);
  end if;

  return coalesce((
    select jsonb_agg(app.money_account_json(p.household_id, p.id) order by p.sort_order, p.created_at, p.id)
      from app.profile p
     where p.household_id = (r.a).household_id and p.active and p.kind = 'child'
       and (r.mode = 'all' or p.id = (r.a).profile_id)), '[]'::jsonb);
end $$;

-- One child's bookings, newest first: {items: [...], next_before: <id of the last item, or null
-- after the last page>}. p_before is the previous page's next_before.
create function api.pocket_money_history(p_actor uuid, p_profile uuid, p_before uuid default null,
                                         p_limit int default 50)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  r       record;
  v_limit int := least(greatest(coalesce(p_limit, 50), 1), 200);
  c       app.money_transaction;
  v_items jsonb;
  v_count int;
begin
  select * into r from app.money_reader(p_actor);
  if not app.module_on((r.a).household_id, 'pocket_money') or r.mode = 'wall' then
    return jsonb_build_object('items', '[]'::jsonb, 'next_before', null);
  end if;
  -- A child of the household, also one who left; a child reads only its own.
  if p_profile is null or not exists (select 1 from app.profile p
                                       where p.id = p_profile and p.household_id = (r.a).household_id
                                         and p.kind = 'child') then
    perform app.money_raise('money_not_child');
  end if;
  if r.mode = 'self' and p_profile <> (r.a).profile_id then
    perform app.money_raise('money_not_yours');
  end if;
  if p_before is not null then
    select * into c from app.money_transaction t where t.id = p_before and t.profile_id = p_profile;
    if not found then
      perform app.money_raise('money_invalid');
    end if;
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', t.id, 'amount_minor', t.amount_minor, 'reason', t.reason, 'note', t.note,
           'booked_on', t.booked_on, 'created_at', t.created_at,
           'created_by_profile_id', t.created_by_profile_id,
           'request_id', case when t.source_type = 'request' then t.source_id::uuid end)
           order by t.booked_on desc, t.created_at desc, t.id desc), '[]'::jsonb),
         count(*)
    into v_items, v_count
    from (select * from app.money_transaction t
           where t.profile_id = p_profile
             and (p_before is null or (t.booked_on, t.created_at, t.id) < (c.booked_on, c.created_at, c.id))
           order by t.booked_on desc, t.created_at desc, t.id desc
           limit v_limit) t;

  return jsonb_build_object('items', v_items,
    'next_before', case when v_count = v_limit then v_items -> (v_count - 1) -> 'id' end);
end $$;

-- ================================================================== writes: guardians

-- Creates or changes a child's rule (one per child):
-- {profile_id, amount_minor, cadence: weekly|monthly, weekday 1-7 | month_day 1-28|"last",
--  starts_on (today or later; default today)}. A new rule, or one whose start moves, starts on a
-- day from today on: what the child had before is its opening balance. Whatever is due up to
-- today is booked at once. Answers {id, booked, next_on}.
create function api.allowance_save(p_actor uuid, p_rule jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  a         app.actor_t := app.actor(p_actor);
  v_today   date;
  v_profile uuid;
  v_old     app.allowance_rule;
  v_amount  int;
  v_cadence text;
  v_weekday int;
  v_mday    int;
  v_last    boolean := false;
  v_starts  date;
  v_id      uuid;
  v_booked  int;
begin
  perform app.require_module('pocket_money');
  if a.device_class = 'kiosk' then
    raise exception 'not allowed on a kiosk' using errcode = '42501', hint = 'kiosk_forbidden';
  end if;
  perform app.require_guardian(a);
  if jsonb_typeof(p_rule) is distinct from 'object' or coalesce(p_rule ->> 'profile_id', '')
       !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
    perform app.money_raise('money_invalid');
  end if;
  v_profile := (p_rule ->> 'profile_id')::uuid;
  perform app.money_child(a, v_profile);
  v_today := app.money_today(a.household_id);
  v_amount := app.money_amount(p_rule -> 'amount_minor');
  v_cadence := p_rule ->> 'cadence';
  if v_cadence = 'weekly' then
    if jsonb_typeof(p_rule -> 'weekday') is distinct from 'number'
       or (p_rule ->> 'weekday') !~ '^[1-7]$' or nullif(p_rule -> 'month_day', 'null'::jsonb) is not null then
      perform app.money_raise('money_invalid');
    end if;
    v_weekday := (p_rule ->> 'weekday')::int;
  elsif v_cadence = 'monthly' then
    if nullif(p_rule -> 'weekday', 'null'::jsonb) is not null then
      perform app.money_raise('money_invalid');
    end if;
    if p_rule -> 'month_day' = '"last"'::jsonb then
      v_last := true;
    elsif jsonb_typeof(p_rule -> 'month_day') = 'number' and (p_rule ->> 'month_day') ~ '^[0-9]{1,2}$'
          and (p_rule ->> 'month_day')::int between 1 and 28 then
      v_mday := (p_rule ->> 'month_day')::int;
    else
      perform app.money_raise('money_invalid');
    end if;
  else
    perform app.money_raise('money_invalid');
  end if;
  begin
    v_starts := coalesce(nullif(p_rule ->> 'starts_on', '')::date, v_today);
  exception when others then
    perform app.money_raise('money_invalid');
  end;

  select * into v_old from app.allowance_rule where profile_id = v_profile for update;
  if (v_old.id is null or v_starts <> v_old.starts_on)
     and (v_starts < v_today or v_starts > v_today + 366) then
    perform app.money_raise('money_invalid');
  end if;

  if v_old.id is null then
    insert into app.allowance_rule (household_id, profile_id, amount_minor, cadence, weekday, month_day,
                                    month_last, starts_on, created_by_profile_id)
    values (a.household_id, v_profile, v_amount, v_cadence, v_weekday, v_mday, v_last, v_starts, a.profile_id)
    returning id into v_id;
  else
    v_id := v_old.id;
    update app.allowance_rule
       set amount_minor = v_amount, cadence = v_cadence, weekday = v_weekday, month_day = v_mday,
           month_last = v_last, starts_on = v_starts,
           -- A start moved on: nothing before it is due.
           booked_through = case when v_starts <> v_old.starts_on
                                 then greatest(booked_through, v_starts - 1) else booked_through end,
           updated_at = now()
     where id = v_id;
  end if;
  v_booked := app.allowance_settle(v_id, v_today);

  perform app.audit(a, 'allowance_rule', v_id, case when v_old.id is null then 'create' else 'update' end,
                    jsonb_build_object('profile_id', v_profile, 'amount_minor', v_amount, 'cadence', v_cadence,
                                       'weekday', v_weekday, 'month_day', v_mday, 'month_last', v_last,
                                       'starts_on', v_starts, 'booked', v_booked));
  perform app.broadcast(a.household_id, 'pocket_money');
  return jsonb_build_object('id', v_id, 'booked', v_booked,
    'next_on', (select app.allowance_next_on(r) from app.allowance_rule r where r.id = v_id));
end $$;

-- Pauses or resumes a child's allowance. Pausing first books what is due up to today; resuming
-- skips the paused days (today's allowance is booked if today is a due day). Answers
-- {id, paused, booked, next_on}.
create function api.allowance_pause(p_actor uuid, p_profile uuid, p_paused boolean) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  a       app.actor_t := app.actor(p_actor);
  v_today date;
  r       app.allowance_rule;
  v_n     int := 0;
begin
  perform app.require_module('pocket_money');
  if a.device_class = 'kiosk' then
    raise exception 'not allowed on a kiosk' using errcode = '42501', hint = 'kiosk_forbidden';
  end if;
  perform app.require_guardian(a);
  if p_paused is null then
    perform app.money_raise('money_invalid');
  end if;
  perform app.money_child(a, p_profile);
  select * into r from app.allowance_rule where profile_id = p_profile for update;
  if not found then
    perform app.money_raise('money_rule_not_found');
  end if;
  v_today := app.money_today(a.household_id);

  if p_paused and not r.paused then
    v_n := app.allowance_settle(r.id, v_today);
    update app.allowance_rule set paused = true, updated_at = now() where id = r.id;
  elsif not p_paused and r.paused then
    update app.allowance_rule
       set paused = false, updated_at = now(),
           booked_through = greatest(coalesce(booked_through, starts_on - 1), v_today - 1)
     where id = r.id;
    v_n := app.allowance_settle(r.id, v_today);
  end if;

  perform app.audit(a, 'allowance_rule', r.id, case when p_paused then 'pause' else 'resume' end,
                    jsonb_build_object('profile_id', p_profile, 'booked', v_n));
  perform app.broadcast(a.household_id, 'pocket_money');
  select * into r from app.allowance_rule where id = r.id;
  return jsonb_build_object('id', r.id, 'paused', r.paused, 'booked', v_n, 'next_on', app.allowance_next_on(r));
end $$;

-- A guardian's booking: {key, profile_id, reason, amount_minor, note, booked_on}.
--   key          the client's idempotency key (1-80 characters, a UUID in the app): the same
--                key again answers the booking it made, with replayed true
--   reason       opening (once per child), gift, payout, purchase, adjustment
--   amount_minor positive; payout and purchase lower the balance; an adjustment takes a signed
--                amount and needs a note
--   note         0-80 characters ("Von Oma", "Kiosk")
--   booked_on    the day it happened, default today; not in the future, at most a year back
-- Answers {id, balance_minor, replayed}.
create function api.pocket_money_book(p_actor uuid, p_booking jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  a         app.actor_t := app.actor(p_actor);
  v_today   date;
  v_key     text;
  v_profile uuid;
  v_reason  text;
  v_amount  int;
  v_note    text;
  v_day     date;
  v_stype   text;
  v_sid     text;
  v_old     app.money_transaction;
  v_id      uuid;
begin
  perform app.require_module('pocket_money');
  if a.device_class = 'kiosk' then
    raise exception 'not allowed on a kiosk' using errcode = '42501', hint = 'kiosk_forbidden';
  end if;
  perform app.require_guardian(a);
  if jsonb_typeof(p_booking) is distinct from 'object'
     or jsonb_typeof(p_booking -> 'key') is distinct from 'string'
     or length(p_booking ->> 'key') not between 1 and 80
     or coalesce(p_booking ->> 'profile_id', '') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
     or coalesce(p_booking ->> 'reason', '') not in ('opening', 'gift', 'payout', 'purchase', 'adjustment') then
    perform app.money_raise('money_invalid');
  end if;
  v_key := p_booking ->> 'key';
  v_profile := (p_booking ->> 'profile_id')::uuid;
  v_reason := p_booking ->> 'reason';
  perform app.money_child(a, v_profile);
  v_today := app.money_today(a.household_id);
  v_amount := app.money_amount(p_booking -> 'amount_minor', v_reason = 'adjustment');
  v_note := app.money_text(p_booking -> 'note', 80);
  if v_reason = 'adjustment' and v_note is null then
    perform app.money_raise('money_invalid');
  end if;
  begin
    v_day := coalesce(nullif(p_booking ->> 'booked_on', '')::date, v_today);
  exception when others then
    perform app.money_raise('money_invalid');
  end;
  if v_day > v_today or v_day < v_today - 366 then
    perform app.money_raise('money_invalid');
  end if;
  if v_reason in ('payout', 'purchase') then
    v_amount := -v_amount;
  end if;
  if v_reason = 'opening' then
    v_stype := 'opening';
    v_sid := v_profile::text;
  else
    v_stype := 'booking';
    v_sid := v_key;
  end if;

  -- One booking per key, one opening per child: a retry answers what is there.
  perform 1 from app.profile where id = v_profile for update;
  select * into v_old from app.money_transaction
   where household_id = a.household_id and source_type = v_stype and source_id = v_sid;
  if found then
    if v_old.profile_id = v_profile and v_old.reason = v_reason and v_old.amount_minor = v_amount then
      return jsonb_build_object('id', v_old.id, 'balance_minor', app.money_balance(v_profile), 'replayed', true);
    end if;
    perform app.money_raise(case when v_reason = 'opening' then 'money_opening_exists' else 'money_key_reused' end);
  end if;

  if v_reason in ('payout', 'purchase') then
    perform app.money_check_debit(a.household_id, v_profile, -v_amount);
  end if;
  v_id := app.money_book(a.household_id, v_profile, v_amount, v_reason, v_note, v_stype, v_sid, v_day, a.profile_id);

  perform app.audit(a, 'money_transaction', v_id, 'book',
                    jsonb_build_object('profile_id', v_profile, 'reason', v_reason, 'amount_minor', v_amount,
                                       'note', v_note, 'booked_on', v_day));
  perform app.broadcast(a.household_id, 'pocket_money');
  return jsonb_build_object('id', v_id, 'balance_minor', app.money_balance(v_profile), 'replayed', false);
end $$;

-- A guardian confirms or declines a child's request, with the step-up of api.reward_decide.
-- Approving books the payout (note: the child's note) in the same transaction; declining needs a
-- reason of 1-120 characters, which the child reads. Answers {id, status, transaction_id}.
create function api.pocket_money_decide(p_actor uuid, p_request_id uuid, p_approve boolean, p_reason text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  a        app.actor_t := app.actor(p_actor);
  q        app.money_request;
  v_reason text := nullif(btrim(coalesce(p_reason, '')), '');
  v_tx     uuid;
begin
  perform app.require_module('pocket_money');
  if a.device_class = 'kiosk' then
    raise exception 'not allowed on a kiosk' using errcode = '42501', hint = 'kiosk_forbidden';
  end if;
  perform app.require_guardian(a);
  if p_approve is null or length(coalesce(v_reason, '')) > 120 then
    perform app.money_raise('money_invalid');
  end if;
  select * into q from app.money_request
   where id = p_request_id and household_id = a.household_id for update;
  if not found then
    perform app.money_raise('money_request_not_found');
  end if;
  if q.status <> 'requested' then
    perform app.money_raise('money_request_not_open');
  end if;

  if p_approve then
    perform app.money_check_debit(a.household_id, q.profile_id, q.amount_minor);
    v_tx := app.money_book(a.household_id, q.profile_id, -q.amount_minor, 'payout', q.note, 'request',
                           q.id::text, app.money_today(a.household_id), a.profile_id);
    update app.money_request set status = 'approved', decided_by_profile_id = a.profile_id,
           decided_at = now(), reason = v_reason
     where id = q.id;
  else
    if v_reason is null then
      perform app.money_raise('money_reason_required');
    end if;
    update app.money_request set status = 'declined', decided_by_profile_id = a.profile_id,
           decided_at = now(), reason = v_reason
     where id = q.id;
  end if;

  perform app.audit(a, 'money_request', q.id, case when p_approve then 'approve' else 'decline' end,
                    jsonb_build_object('profile_id', q.profile_id, 'amount_minor', q.amount_minor,
                                       'reason', v_reason, 'transaction_id', v_tx));
  perform app.broadcast(a.household_id, 'pocket_money');
  return jsonb_build_object('id', q.id, 'status', case when p_approve then 'approved' else 'declined' end,
                            'transaction_id', v_tx);
end $$;

-- ================================================================== writes: the child

-- The acting child asks for a payout of p_amount_minor (1-100000000) with an optional note
-- (0-80 characters). One open request at a time; not more than the balance unless advances are
-- allowed. Answers {id}.
create function api.pocket_money_request(p_actor uuid, p_amount_minor int, p_note text default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  a      app.actor_t := app.actor(p_actor);
  v_note text := nullif(btrim(coalesce(p_note, '')), '');
  v_id   uuid;
begin
  perform app.require_module('pocket_money');
  if a.device_class = 'kiosk' then
    raise exception 'not allowed on a kiosk' using errcode = '42501', hint = 'kiosk_forbidden';
  end if;
  if (select p.kind from app.profile p where p.id = a.profile_id) is distinct from 'child' then
    perform app.money_raise('money_not_yours');
  end if;
  if p_amount_minor is null or p_amount_minor not between 1 and 100000000 or length(coalesce(v_note, '')) > 80 then
    perform app.money_raise('money_invalid');
  end if;
  perform 1 from app.profile where id = a.profile_id for update;
  if exists (select 1 from app.money_request q where q.profile_id = a.profile_id and q.status = 'requested') then
    perform app.money_raise('money_request_open');
  end if;
  perform app.money_check_debit(a.household_id, a.profile_id, p_amount_minor);

  insert into app.money_request (household_id, profile_id, amount_minor, note)
  values (a.household_id, a.profile_id, p_amount_minor, v_note)
  returning id into v_id;
  perform app.audit(a, 'money_request', v_id, 'request',
                    jsonb_build_object('amount_minor', p_amount_minor, 'note', v_note));
  perform app.broadcast(a.household_id, 'pocket_money');
  return jsonb_build_object('id', v_id);
end $$;

-- The acting child takes its open request back. Answers {id}.
create function api.pocket_money_withdraw(p_actor uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  a    app.actor_t := app.actor(p_actor);
  v_id uuid;
begin
  perform app.require_module('pocket_money');
  if a.device_class = 'kiosk' then
    raise exception 'not allowed on a kiosk' using errcode = '42501', hint = 'kiosk_forbidden';
  end if;
  if (select p.kind from app.profile p where p.id = a.profile_id) is distinct from 'child' then
    perform app.money_raise('money_not_yours');
  end if;
  update app.money_request set status = 'withdrawn', decided_at = now()
   where profile_id = a.profile_id and status = 'requested'
  returning id into v_id;
  if v_id is null then
    perform app.money_raise('money_request_not_found');
  end if;
  perform app.audit(a, 'money_request', v_id, 'withdraw');
  perform app.broadcast(a.household_id, 'pocket_money');
  return jsonb_build_object('id', v_id);
end $$;

-- The goal: {profile_id (default: the acting child), title (1-60), price_minor, icon_key}. Sets
-- the child's open goal, or changes it. A new price is checked against the balance at once:
-- reached_at stays while the price is still reached, is set when it is reached now, and is
-- cleared when it is not. Answers {id, reached_at}.
create function api.savings_goal_save(p_actor uuid, p_goal jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  a         app.actor_t := app.actor(p_actor);
  v_profile uuid;
  v_title   text;
  v_price   int;
  v_icon    text;
  v_old     app.savings_goal;
  v_id      uuid;
  v_reached timestamptz;
begin
  perform app.require_module('pocket_money');
  if a.device_class = 'kiosk' then
    raise exception 'not allowed on a kiosk' using errcode = '42501', hint = 'kiosk_forbidden';
  end if;
  if jsonb_typeof(p_goal) is distinct from 'object' then
    perform app.money_raise('money_invalid');
  end if;
  if nullif(p_goal ->> 'profile_id', '') is null then
    v_profile := a.profile_id;
  elsif (p_goal ->> 'profile_id') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
    v_profile := (p_goal ->> 'profile_id')::uuid;
  else
    perform app.money_raise('money_invalid');
  end if;
  perform app.money_self_or_guardian(a, v_profile);
  v_title := app.money_text(p_goal -> 'title', 60);
  v_price := app.money_amount(p_goal -> 'price_minor');
  v_icon := app.money_text(p_goal -> 'icon_key', 40);
  if v_title is null or (v_icon is not null and v_icon !~ '^[a-z0-9_]{1,40}$') then
    perform app.money_raise('money_invalid');
  end if;

  perform 1 from app.profile where id = v_profile for update;
  select * into v_old from app.savings_goal where profile_id = v_profile and closed_at is null for update;
  v_reached := case when app.money_balance(v_profile) >= v_price then coalesce(v_old.reached_at, now()) end;
  if v_old.id is null then
    insert into app.savings_goal (household_id, profile_id, title, price_minor, icon_key, reached_at,
                                  created_by_profile_id)
    values (a.household_id, v_profile, v_title, v_price, v_icon, v_reached, a.profile_id)
    returning id into v_id;
  else
    v_id := v_old.id;
    update app.savings_goal set title = v_title, price_minor = v_price, icon_key = v_icon,
           reached_at = case when v_price = v_old.price_minor then v_old.reached_at else v_reached end,
           updated_at = now()
     where id = v_id
    returning reached_at into v_reached;
  end if;

  perform app.audit(a, 'savings_goal', v_id, case when v_old.id is null then 'create' else 'update' end,
                    jsonb_build_object('profile_id', v_profile, 'title', v_title, 'price_minor', v_price,
                                       'icon_key', v_icon));
  perform app.broadcast(a.household_id, 'pocket_money');
  return jsonb_build_object('id', v_id, 'reached_at', v_reached);
end $$;

-- Closes the child's open goal (bought, or given up). Answers {id}.
create function api.savings_goal_close(p_actor uuid, p_profile uuid default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  a         app.actor_t := app.actor(p_actor);
  v_profile uuid := coalesce(p_profile, a.profile_id);
  v_id      uuid;
begin
  perform app.require_module('pocket_money');
  if a.device_class = 'kiosk' then
    raise exception 'not allowed on a kiosk' using errcode = '42501', hint = 'kiosk_forbidden';
  end if;
  perform app.money_self_or_guardian(a, v_profile);
  update app.savings_goal set closed_at = now(), updated_at = now()
   where profile_id = v_profile and closed_at is null
  returning id into v_id;
  if v_id is null then
    perform app.money_raise('money_goal_not_found');
  end if;
  perform app.audit(a, 'savings_goal', v_id, 'close', jsonb_build_object('profile_id', v_profile));
  perform app.broadcast(a.household_id, 'pocket_money');
  return jsonb_build_object('id', v_id);
end $$;

-- ================================================================== the allowance job

-- Books every due allowance up to "today" of each live household with the module on, in the
-- household's own time zone (p_today, when given, is "today" for every household: for a manual
-- catch-up and the tests). A household whose booking fails is left for the next run and the
-- others go on. Answers {households, booked, failed}.
create function app.pocket_money_book_due(p_today date default null) returns jsonb
language plpgsql set search_path = '' as $$
declare
  h        record;
  r        record;
  v_n      int;
  v_hh     int := 0;
  v_booked int := 0;
  v_failed int := 0;
begin
  for h in select x.id, coalesce(p_today, (now() at time zone x.timezone)::date) as today
             from app.household x
            where x.deleted_at is null and app.module_on(x.id, 'pocket_money')
            order by x.id loop
    v_hh := v_hh + 1;
    begin
      v_n := 0;
      for r in select id from app.allowance_rule where household_id = h.id order by id loop
        v_n := v_n + app.allowance_settle(r.id, h.today);
      end loop;
      if v_n > 0 then
        perform app.broadcast(h.id, 'pocket_money');
      end if;
      v_booked := v_booked + v_n;
    exception when others then
      v_failed := v_failed + 1;
      raise warning 'pocket money: household % not booked: %', h.id, sqlerrm;
    end;
  end loop;
  return jsonb_build_object('households', v_hh, 'booked', v_booked, 'failed', v_failed);
end $$;

-- The same for the service role (an Edge Function or an operator with the service key).
create function api.pocket_money_nightly() returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  if not app.is_service_role() then
    raise exception 'service role required' using errcode = '42501', hint = 'service_role_required';
  end if;
  return app.pocket_money_book_due(null);
end $$;

-- ================================================================== triggers on the settings

-- The currency is fixed once a booking exists: refuses a change of its value and a reset. A
-- household being deleted takes its settings along.
create function app.money_currency_lock() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_row app.household_setting := case when tg_op = 'DELETE' then old else new end;
  v_old jsonb;
  v_new jsonb;
begin
  if v_row.key <> 'pocket_money.currency' or v_row.profile_id is not null or v_row.device_id is not null then
    return v_row;
  end if;
  if tg_op = 'DELETE' and pg_trigger_depth() > 1 then
    return old;
  end if;
  -- An insert may be the first half of an upsert (api.set_setting): the row that is there, if
  -- any, is the old value.
  v_old := case when tg_op = 'INSERT'
                then coalesce((select s.value from app.household_setting s
                                where s.household_id = v_row.household_id and s.key = v_row.key
                                  and s.profile_id is null and s.device_id is null),
                              app.setting_default(v_row.household_id, v_row.key))
                else old.value end;
  v_new := case when tg_op = 'DELETE' then null else new.value end;
  -- A reset is refused even to the same value: the household's own row is what keeps the
  -- currency when the region changes later.
  if v_old is distinct from v_new
     and exists (select 1 from app.money_transaction t where t.household_id = v_row.household_id) then
    perform app.money_raise('money_currency_locked');
  end if;
  return v_row;
end $$;

create trigger money_currency_lock before insert or update or delete on app.household_setting
  for each row execute function app.money_currency_lock();

-- Switched on again: the time the module was off is not caught up. Every rule of the household
-- counts as settled up to yesterday; today's allowance is booked by the next run.
create function app.money_module_follow() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_row     app.household_setting := case when tg_op = 'DELETE' then old else new end;
  v_was_on  boolean;
  v_today   date;
begin
  if v_row.key <> 'module.pocket_money' or v_row.profile_id is not null or v_row.device_id is not null
     or tg_op = 'DELETE' then
    return null;
  end if;
  v_was_on := case when tg_op = 'UPDATE' then old.value is distinct from 'false'::jsonb
                   else app.setting_default(v_row.household_id, v_row.key) is distinct from 'false'::jsonb end;
  if v_was_on or not app.module_on(v_row.household_id, 'pocket_money') then
    return null;
  end if;
  v_today := app.money_today(v_row.household_id);
  if v_today is null then
    return null;
  end if;
  update app.allowance_rule
     set booked_through = greatest(coalesce(booked_through, starts_on - 1), v_today - 1)
   where household_id = v_row.household_id;
  return null;
end $$;

create trigger money_module_follow after insert or update on app.household_setting
  for each row execute function app.money_module_follow();

-- ================================================================== notices

alter table app.notice_dismissal drop constraint notice_dismissal_notice_key_check;
alter table app.notice_dismissal add constraint notice_dismissal_notice_key_check
  check (notice_key ~ '^(join|signin|mfa_reset|password_reset_issued|shopping|money_request|money_decided):[0-9a-f-]{1,40}$');

-- As in 20261130111000_module_shopping.sql, plus the two pocket money notices while the module is
-- on: `money_request` to a guardian (app.guardian_ok) whose notify.pocket_money_request is on, one
-- per open request (`name` the child, `profile_id` the child, `at` the request, `data`
-- {request_id, amount_minor, currency, note}); `money_decided` to the child, its latest decided
-- request if decided within 14 days (`name` and `profile_id` the guardian who decided, `at` the
-- decision, `data` {request_id, status, amount_minor, currency, reason}).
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

  if app.module_on(a.household_id, 'pocket_money') then
    if app.guardian_ok(a)
       and app.setting_value(a.household_id, 'notify.pocket_money_request', a.profile_id)
             is distinct from 'false'::jsonb then
      return query
      select 'money_request:' || q.id::text, 'money_request'::text, q.requested_at, p.display_name, null::uuid,
             q.profile_id, jsonb_build_object('request_id', q.id, 'amount_minor', q.amount_minor,
                                              'currency', app.money_currency(a.household_id), 'note', q.note)
        from app.money_request q
        join app.profile p on p.id = q.profile_id
       where q.household_id = a.household_id
         and q.status = 'requested'
         and q.profile_id <> a.profile_id
         and not exists (select 1 from app.notice_dismissal d
                          where d.profile_id = a.profile_id and d.notice_key = 'money_request:' || q.id::text);
    end if;

    return query
    select 'money_decided:' || q.id::text, 'money_decided'::text, q.decided_at, g.display_name, null::uuid,
           q.decided_by_profile_id,
           jsonb_build_object('request_id', q.id, 'status', q.status, 'amount_minor', q.amount_minor,
                              'currency', app.money_currency(a.household_id), 'reason', q.reason)
      from (select * from app.money_request x
             where x.household_id = a.household_id and x.profile_id = a.profile_id
               and x.status in ('approved', 'declined')
             order by x.decided_at desc, x.id desc
             limit 1) q
      left join app.profile g on g.id = q.decided_by_profile_id
     where q.decided_at > now() - interval '14 days'
       and not exists (select 1 from app.notice_dismissal d
                        where d.profile_id = a.profile_id and d.notice_key = 'money_decided:' || q.id::text);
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

-- ================================================================== grants

revoke all on function api.pocket_money(uuid), api.pocket_money_history(uuid, uuid, uuid, int),
  api.allowance_save(uuid, jsonb), api.allowance_pause(uuid, uuid, boolean),
  api.pocket_money_book(uuid, jsonb), api.pocket_money_decide(uuid, uuid, boolean, text),
  api.pocket_money_request(uuid, int, text), api.pocket_money_withdraw(uuid),
  api.savings_goal_save(uuid, jsonb), api.savings_goal_close(uuid, uuid)
  from public, anon;
grant execute on function api.pocket_money(uuid), api.pocket_money_history(uuid, uuid, uuid, int),
  api.allowance_save(uuid, jsonb), api.allowance_pause(uuid, uuid, boolean),
  api.pocket_money_book(uuid, jsonb), api.pocket_money_decide(uuid, uuid, boolean, text),
  api.pocket_money_request(uuid, int, text), api.pocket_money_withdraw(uuid),
  api.savings_goal_save(uuid, jsonb), api.savings_goal_close(uuid, uuid)
  to authenticated;

revoke all on function api.pocket_money_nightly() from public, anon, authenticated;
grant execute on function api.pocket_money_nightly() to service_role;

-- Internal: a new app function is executable by PUBLIC unless revoked here.
revoke all on function app.money_transaction_append_only(), app.money_raise(text), app.money_today(uuid),
  app.money_balance(uuid), app.money_currency(uuid), app.money_amount(jsonb, boolean), app.money_text(jsonb, int),
  app.money_child(app.actor_t, uuid), app.money_self_or_guardian(app.actor_t, uuid),
  app.money_check_debit(uuid, uuid, int), app.money_goal_check(uuid),
  app.money_book(uuid, uuid, int, text, text, text, text, date, uuid),
  app.allowance_due_days(app.allowance_rule, date, date), app.allowance_next_on(app.allowance_rule),
  app.allowance_settle(uuid, date), app.allowance_json(app.allowance_rule), app.money_account_json(uuid, uuid),
  app.money_reader(uuid), app.pocket_money_book_due(date), app.money_currency_lock(), app.money_module_follow()
  from public, anon, authenticated, service_role;

-- ================================================================== export

-- After Ämtli's and the services' tables.
insert into app.export_table (name, position, omit, keep) values
  ('allowance_rule',    400, '{}', null),
  ('money_transaction', 401, '{}', null),
  ('money_request',     402, '{}', null),
  ('savings_goal',      403, '{}', null);

-- ================================================================== announce

-- As in 20261130130000_holidays_core.sql (the newest definition before this one), plus
-- 'pocket-money'.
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
      'modules', 'household-holidays', 'pocket-money'
    )
  );
$$;
