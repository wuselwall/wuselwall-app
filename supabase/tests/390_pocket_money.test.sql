begin;
select plan(161);

-- Pocket money (specs/31), migrations/20261201100000_pocket_money.sql: the switch (off by
-- default), the settings and the currency, the allowance rules, every kind of booking, the
-- append-only ledger, who reads which account, requests and decisions with their step-up and
-- notices, the savings goal, the allowance job (its day, retries, missed weeks, the month's last
-- day, a paused rule, time zones, a household with the module off or deleted), the refusals for
-- another household, a revoked device and an anonymous caller, the export, off and on again, and
-- deleting a child, a guardian and a household.
-- Start from an empty system, whatever the database already holds (all rolled back).
delete from app.household;
delete from app.setup_token;
insert into app.setup_token (token_hash) values (encode(extensions.digest('dev-setup', 'sha256'), 'hex'));

create temp table ids (name text primary key, id uuid);
grant all on ids to public;
create temp table devs (name text primary key, usr uuid, dev uuid, hh uuid, cls text);
grant all on devs to public;
create temp table users (name text primary key, usr uuid);
grant all on users to public;
create temp table snap (name text primary key, v jsonb);
grant all on snap to public;

create function pg_temp.id(p_name text) returns uuid language sql stable as $$
  select id from ids where name = p_name
$$;
create function pg_temp.today() returns date language sql stable as $$
  select (now() at time zone 'Europe/Berlin')::date
$$;
create function pg_temp.dow(p_day date) returns int language sql immutable as $$
  select extract(isodow from p_day)::int
$$;

-- Switches to the device's Auth user, as PostgREST would with its JWT.
create function pg_temp.act_as_dev(p_name text) returns void language plpgsql as $$
declare d devs;
begin
  select * into d from devs where name = p_name;
  perform set_config('role', 'none', true);
  perform set_config('request.jwt.claims', jsonb_build_object('sub', d.usr, 'role', 'authenticated',
    'household_id', d.hh, 'device_id', d.dev, 'device_class', d.cls)::text, true);
  perform set_config('role', 'authenticated', true);
end $$;
create function pg_temp.owner() returns void language plpgsql as $$
begin
  perform set_config('role', 'none', true);
  perform set_config('request.jwt.claims', '', true);
end $$;
create function pg_temp.as_service() returns void language plpgsql as $$
begin
  perform set_config('role', 'none', true);
  perform set_config('request.jwt.claims', '{"role":"service_role"}', true);
  perform set_config('role', 'service_role', true);
end $$;

create function pg_temp.add_dev(p_name text, p_user text, p_hh text, p_profile text, p_class text,
  p_register text, p_revoked boolean default false) returns void language plpgsql as $$
declare
  v_id  uuid := gen_random_uuid();
  v_usr uuid := (select usr from users where name = p_user);
begin
  insert into app.device (id, household_id, auth_user_id, label, class, register, profile_id, revoked_at)
  values (v_id, pg_temp.id(p_hh), v_usr, p_name, p_class, p_register, pg_temp.id(p_profile),
          case when p_revoked then now() end);
  insert into devs values (p_name, v_usr, v_id, pg_temp.id(p_hh), p_class);
end $$;

create function pg_temp.child(p_name text, p_hh text, p_active boolean default true) returns void language plpgsql as $$
begin
  with ins as (insert into app.profile (household_id, display_name, role, kind, active, sort_order)
    values (pg_temp.id(p_hh), initcap(p_name), 'member', 'child', p_active,
            (select count(*) from ids)::int * 10) returning id)
  insert into ids select p_name, id from ins;
end $$;

-- The answer of p_sql as device p_dev (the owner again afterwards).
create function pg_temp.call(p_dev text, p_sql text) returns jsonb language plpgsql as $$
declare r jsonb;
begin
  perform pg_temp.act_as_dev(p_dev);
  execute p_sql into r;
  perform pg_temp.owner();
  return r;
end $$;

-- The hint of the error p_sql raises as device p_dev, or 'no error'.
create function pg_temp.hint(p_dev text, p_sql text) returns text language plpgsql as $$
declare v_hint text;
begin
  perform pg_temp.act_as_dev(p_dev);
  begin
    execute p_sql;
    v_hint := 'no error';
  exception when others then
    get stacked diagnostics v_hint = pg_exception_hint;
  end;
  perform pg_temp.owner();
  return v_hint;
end $$;

-- The SQLSTATE of the error p_sql raises as the current role, or 'ok'.
create function pg_temp.state(p_sql text) returns text language plpgsql as $$
begin
  execute p_sql;
  return 'ok';
exception when others then
  return sqlstate;
end $$;

-- A guardian's booking, as SQL.
create function pg_temp.book_sql(p_key text, p_child text, p_reason text, p_amount numeric,
  p_note text default null, p_day date default null) returns text language sql stable as $$
  select format('select api.pocket_money_book(null, %L::jsonb)', jsonb_strip_nulls(jsonb_build_object(
    'key', p_key, 'profile_id', pg_temp.id(p_child), 'reason', p_reason, 'amount_minor', p_amount,
    'note', p_note, 'booked_on', p_day)))
$$;
create function pg_temp.book(p_key text, p_child text, p_reason text, p_amount numeric,
  p_note text default null, p_day date default null) returns jsonb language sql as $$
  select pg_temp.call('papa', pg_temp.book_sql(p_key, p_child, p_reason, p_amount, p_note, p_day))
$$;
create function pg_temp.balance(p_child text) returns bigint language sql stable as $$
  select coalesce(sum(amount_minor), 0)::bigint from app.money_transaction where profile_id = pg_temp.id(p_child)
$$;
create function pg_temp.rows_of(p_child text) returns int language sql stable as $$
  select count(*)::int from app.money_transaction where profile_id = pg_temp.id(p_child)
$$;
create function pg_temp.rule_sql(p_rule jsonb) returns text language sql immutable as $$
  select format('select api.allowance_save(null, %L::jsonb)', p_rule)
$$;
-- The notice kinds (and the first key of p_kind) an actor sees on a device.
create function pg_temp.kinds(p_dev text, p_actor text default null) returns text language sql as $$
  select coalesce((select string_agg(x ->> 'kind', ',' order by x ->> 'kind')
                     from jsonb_array_elements(pg_temp.call(p_dev, format('select api.notices(%L)', pg_temp.id(p_actor)))) x), '')
$$;
create function pg_temp.notice(p_dev text, p_kind text) returns jsonb language sql as $$
  select x from jsonb_array_elements(pg_temp.call(p_dev, 'select api.notices(null)')) x where x ->> 'kind' = p_kind limit 1
$$;

-- ---- household A: Papa (guardian), Opa (an adult), Lotta and Mia (children), a child who left;
-- ---- household B: Bea and her child ---------------------------------------------------------------
create temp table sa as
  select api.setup_household('dev-setup', 'A', 'a@example.org', 'longpassword1', 'Papa', '#111111', '123456') r;
grant all on sa to public;
insert into ids select 'hh_a', (r ->> 'household_id')::uuid from sa;
insert into ids select 'papa', (r ->> 'profile_id')::uuid from sa;
insert into users select 'papa', auth_user_id from app.profile where id = pg_temp.id('papa');
insert into users select n, app.create_auth_user(n || '@example.org', 'longpassword1')
  from unnest(array['bea', 'opa', 'lotta', 'papa_old', 'ipad', 'kiosk']) n;
update app.household set timezone = 'Europe/Berlin' where id = pg_temp.id('hh_a');

insert into app.household (name) values ('B');
insert into ids select 'hh_b', id from app.household where name = 'B';
with ins as (insert into app.profile (household_id, display_name, role, auth_user_id)
  select pg_temp.id('hh_b'), 'Bea', 'guardian', usr from users where name = 'bea' returning id)
insert into ids select 'bea', id from ins;
with ins as (insert into app.profile (household_id, display_name, role, auth_user_id)
  select pg_temp.id('hh_a'), 'Opa', 'member', usr from users where name = 'opa' returning id)
insert into ids select 'opa', id from ins;
select pg_temp.child('lotta', 'hh_a');
update app.profile set auth_user_id = (select usr from users where name = 'lotta') where id = pg_temp.id('lotta');
select pg_temp.child('mia', 'hh_a');
select pg_temp.child('ex', 'hh_a', false);
select pg_temp.child('bkind', 'hh_b');

select pg_temp.add_dev('papa', 'papa', 'hh_a', 'papa', 'personal', 'adult');
select pg_temp.add_dev('opa', 'opa', 'hh_a', 'opa', 'personal', 'adult');
select pg_temp.add_dev('lotta', 'lotta', 'hh_a', 'lotta', 'personal', 'kid');
select pg_temp.add_dev('ipad', 'ipad', 'hh_a', null, 'shared', 'adult');
select pg_temp.add_dev('kiosk', 'kiosk', 'hh_a', null, 'kiosk', 'kiosk');
select pg_temp.add_dev('papa_old', 'papa_old', 'hh_a', 'papa', 'personal', 'adult', true);
select pg_temp.add_dev('bea', 'bea', 'hh_b', 'bea', 'personal', 'adult');
-- Switzerland: the currency follows the country until the first booking.
insert into app.household_setting (household_id, key, value) values (pg_temp.id('hh_a'), 'household.region', '"CH-ZH"');

-- ---- 1. The catalogue and the shape ------------------------------------------------------------------
select is((select jsonb_build_object('scope', scope, 'type', type, 'default', default_value, 'self', self_service)
             from app.setting_definition where key = 'module.pocket_money'),
  '{"scope":"household","type":"boolean","default":false,"self":false}'::jsonb,
  'the switch is a household switch, off by default, for a guardian');
select is((select jsonb_object_agg(key, jsonb_build_array(scope, type, default_value, constraints, self_service))
             from app.setting_definition where key like 'pocket_money.%' or key like 'notify.pocket_money_%'),
  '{"pocket_money.currency": ["household", "enum", "EUR", {"values": ["CHF", "EUR", "GBP", "USD"]}, false],
    "pocket_money.allow_advance": ["household", "boolean", false, {}, false],
    "pocket_money.on_wall": ["household", "boolean", false, {}, false],
    "notify.pocket_money_request": ["member", "boolean", true, {}, true],
    "notify.pocket_money_booked": ["member", "boolean", true, {}, true]}'::jsonb,
  'the currency (EUR), advances and the wall (off), and two notifications each member sets (on)');
select is((select jsonb_object_agg(country, value) from app.setting_country_default where key = 'pocket_money.currency'),
  '{"CH":"CHF","LI":"CHF","GB":"GBP","US":"USD"}'::jsonb, 'the currency follows the country: CHF, GBP, USD');
select ok(api.server_info() -> 'features' ?& array['pocket-money', 'household-holidays', 'modules', 'birthday-list'],
  'the server announces pocket-money and keeps what it announced before');
select is((select count(*)::int from pg_class where oid in ('app.allowance_rule'::regclass, 'app.money_transaction'::regclass,
             'app.money_request'::regclass, 'app.savings_goal'::regclass) and relrowsecurity and relforcerowsecurity), 4,
  'RLS is enabled and forced on the four tables');
select is((select string_agg(table_name, ',' order by table_name) from app.module_table where module = 'pocket_money'),
  'allowance_rule,money_request,money_transaction,savings_goal', 'all four follow the switch');
select is((select string_agg(name, ',' order by position) from app.export_table where name in
             ('allowance_rule', 'money_transaction', 'money_request', 'savings_goal')),
  'allowance_rule,money_transaction,money_request,savings_goal', 'the export carries the four tables');
select is((select count(*)::int from unnest(array['app.allowance_rule', 'app.money_transaction', 'app.money_request', 'app.savings_goal']) t,
             unnest(array['anon', 'authenticated', 'service_role']) r,
             unnest(array['select', 'insert', 'update', 'delete']) p
            where has_table_privilege(r, t, p)), 0,
  'no device role and not the service role holds any privilege on them: reads and writes go through the functions');

-- ---- 2. Off by default ---------------------------------------------------------------------------------
select ok(not app.module_on(pg_temp.id('hh_a'), 'pocket_money'), 'a household has pocket money off at first');
select is(pg_temp.call('papa', 'select api.pocket_money(null)'), '[]'::jsonb, 'off: the accounts read empty');
select is(pg_temp.call('papa', format('select api.pocket_money_history(null, %L)', pg_temp.id('lotta'))),
  '{"items":[],"next_before":null}'::jsonb, 'off: the history reads empty');
select is(array[
    pg_temp.hint('papa', pg_temp.rule_sql(jsonb_build_object('profile_id', pg_temp.id('lotta'), 'amount_minor', 500, 'cadence', 'weekly', 'weekday', 1))),
    pg_temp.hint('papa', format('select api.allowance_pause(null, %L, true)', pg_temp.id('lotta'))),
    pg_temp.hint('papa', pg_temp.book_sql('k0', 'lotta', 'gift', 100)),
    pg_temp.hint('papa', format('select api.pocket_money_decide(null, %L, true, null)', gen_random_uuid())),
    pg_temp.hint('papa', format('select api.savings_goal_save(null, %L::jsonb)', jsonb_build_object('profile_id', pg_temp.id('lotta'), 'title', 'Velo', 'price_minor', 100))),
    pg_temp.hint('papa', format('select api.savings_goal_close(null, %L)', pg_temp.id('lotta'))),
    pg_temp.hint('lotta', 'select api.pocket_money_request(null, 100, null)'),
    pg_temp.hint('lotta', 'select api.pocket_money_withdraw(null)')],
  array_fill('module_off'::text, array[8]), 'off: every write is refused with WW-MOD-001');
select is(pg_temp.kinds('papa'), '', 'off: no notice');
select is(pg_temp.hint('lotta', $$select api.set_setting(null, 'module.pocket_money', 'true')$$), 'guardian_required',
  'a child cannot switch pocket money on');
select is(pg_temp.hint('papa', $$select api.set_setting(null, 'module.pocket_money', 'true')$$), 'no error',
  'a guardian switches it on');
select is(pg_temp.call('papa', $$select value from api.settings where key = 'pocket_money.currency' and profile_id is null$$),
  '"CHF"'::jsonb, 'a Swiss family''s currency is CHF');

-- ---- 3. The allowance rule ------------------------------------------------------------------------------
select is(array(select pg_temp.hint('papa', pg_temp.rule_sql(jsonb_build_object('profile_id', pg_temp.id('lotta')) || x))
                  from unnest(array[
                    '{"amount_minor":0,"cadence":"weekly","weekday":1}',
                    '{"amount_minor":1.5,"cadence":"weekly","weekday":1}',
                    '{"amount_minor":100000001,"cadence":"weekly","weekday":1}',
                    '{"amount_minor":"500","cadence":"weekly","weekday":1}',
                    '{"amount_minor":500,"cadence":"daily"}',
                    '{"amount_minor":500,"cadence":"weekly","weekday":8}',
                    '{"amount_minor":500,"cadence":"weekly","weekday":1,"month_day":3}',
                    '{"amount_minor":500,"cadence":"monthly","month_day":29}',
                    '{"amount_minor":500,"cadence":"monthly","month_day":0}',
                    '{"amount_minor":500,"cadence":"monthly","month_day":"first"}',
                    '{"amount_minor":500,"cadence":"monthly","month_day":1,"weekday":1}',
                    '{"amount_minor":500,"cadence":"weekly","weekday":1,"starts_on":"someday"}',
                    '{"amount_minor":500,"cadence":"weekly","weekday":1,"starts_on":"2020-01-01"}'
                  ]::jsonb[]) x),
  array_fill('money_invalid'::text, array[13]),
  'an amount of 0, a fraction, above 100000000 or as text, an unknown cadence, a weekday 8, a weekly day of the month, a day 29, 0 or "first", a monthly weekday, a start that is no date or in the past');
select is(array[
    pg_temp.hint('papa', pg_temp.rule_sql(jsonb_build_object('profile_id', pg_temp.id('lotta'), 'amount_minor', 500, 'cadence', 'weekly', 'weekday', 1, 'starts_on', pg_temp.today() + 367))),
    pg_temp.hint('papa', 'select api.allowance_save(null, ''[]''::jsonb)'),
    pg_temp.hint('papa', pg_temp.rule_sql('{"profile_id":"x","amount_minor":500,"cadence":"weekly","weekday":1}'))],
  array_fill('money_invalid'::text, array[3]), 'a start more than a year ahead, no object, no profile');
select is(array(select pg_temp.hint('papa', pg_temp.rule_sql(jsonb_build_object('profile_id', pg_temp.id(n),
                         'amount_minor', 500, 'cadence', 'weekly', 'weekday', 1)))
                  from unnest(array['opa', 'papa', 'ex', 'bkind']) n),
  array_fill('money_not_child'::text, array[4]), 'an account is for an active child of the household only');
select is(array[
    pg_temp.hint('opa', pg_temp.rule_sql(jsonb_build_object('profile_id', pg_temp.id('lotta'), 'amount_minor', 500, 'cadence', 'weekly', 'weekday', 1))),
    pg_temp.hint('lotta', pg_temp.rule_sql(jsonb_build_object('profile_id', pg_temp.id('lotta'), 'amount_minor', 500, 'cadence', 'weekly', 'weekday', 1))),
    pg_temp.hint('kiosk', format('select api.allowance_save(%L, %L::jsonb)', pg_temp.id('papa'), jsonb_build_object('profile_id', pg_temp.id('lotta'), 'amount_minor', 500, 'cadence', 'weekly', 'weekday', 1))),
    pg_temp.hint('ipad', format('select api.allowance_save(%L, %L::jsonb)', pg_temp.id('papa'), jsonb_build_object('profile_id', pg_temp.id('lotta'), 'amount_minor', 500, 'cadence', 'weekly', 'weekday', 1)))],
  array['guardian_required', 'guardian_required', 'kiosk_forbidden', 'guardian_required'],
  'only a guardian sets an allowance: not another adult, not a child, not on the wall, not at a shared device without the PIN');
select is((select count(*)::int from app.allowance_rule) + (select count(*)::int from app.money_transaction), 0,
  'and none of those refusals wrote anything');

insert into snap select 'rule_lotta', pg_temp.call('papa', pg_temp.rule_sql(jsonb_build_object('profile_id', pg_temp.id('lotta'),
  'amount_minor', 500, 'cadence', 'weekly', 'weekday', pg_temp.dow(pg_temp.today()))));
select is((select v - 'id' from snap where name = 'rule_lotta'),
  jsonb_build_object('booked', 1, 'next_on', pg_temp.today() + 7),
  'a weekly allowance starting today, on today''s weekday, books today''s allowance at once');
select is((select jsonb_agg(jsonb_build_array(amount_minor, reason, source_type, source_id, booked_on, created_by_profile_id))
             from app.money_transaction where profile_id = pg_temp.id('lotta')),
  jsonb_build_array(jsonb_build_array(500, 'allowance', 'allowance',
    (select v ->> 'id' from snap where name = 'rule_lotta') || ':' || pg_temp.today(), pg_temp.today(), null)),
  'one allowance row: the rule and the day are its source, nobody booked it');
select is(pg_temp.call('papa', pg_temp.rule_sql(jsonb_build_object('profile_id', pg_temp.id('lotta'),
    'amount_minor', 700, 'cadence', 'weekly', 'weekday', pg_temp.dow(pg_temp.today())))) - 'next_on',
  jsonb_build_object('id', (select v -> 'id' from snap where name = 'rule_lotta'), 'booked', 0),
  'saved again (now 7.00), it is the same rule and books nothing twice');
select is((select count(*)::int from app.allowance_rule where profile_id = pg_temp.id('lotta'))
          || '/' || pg_temp.rows_of('lotta'), '1/1', 'one rule per child, one row');
select is(pg_temp.call('papa', pg_temp.rule_sql(jsonb_build_object('profile_id', pg_temp.id('mia'),
    'amount_minor', 2000, 'cadence', 'monthly', 'month_day', 'last', 'starts_on', pg_temp.today() + 1))) - 'id',
  jsonb_build_object('booked', 0, 'next_on',
    (date_trunc('month', pg_temp.today() + 1) + interval '1 month - 1 day')::date),
  'a monthly allowance on the last day, from tomorrow, books nothing yet and names the month''s last day');
select is((select value from app.household_setting where household_id = pg_temp.id('hh_a') and key = 'pocket_money.currency'),
  '"CHF"'::jsonb, 'the first booking fixed the currency as the household''s own value');

-- ---- 4. Bookings ---------------------------------------------------------------------------------------
select is(pg_temp.book('k1', 'mia', 'opening', 1000) - 'id', '{"balance_minor":1000,"replayed":false}'::jsonb,
  'an opening balance for Mia');
select is(pg_temp.book('k1b', 'mia', 'opening', 1000) - 'id', '{"balance_minor":1000,"replayed":true}'::jsonb,
  'the same opening again answers the one that is there');
select is(pg_temp.hint('papa', pg_temp.book_sql('k1c', 'mia', 'opening', 1500)), 'money_opening_exists',
  'a second, different opening is refused: one per child');
select is(pg_temp.book('k2', 'lotta', 'gift', 2000, 'Von Oma') - 'id', '{"balance_minor":2500,"replayed":false}'::jsonb,
  'a gift from Oma');
insert into snap select 'k2', pg_temp.book('k2', 'lotta', 'gift', 2000, 'Von Oma');
select is((select (v ->> 'replayed')::boolean::text || '/' || (v ->> 'balance_minor') from snap where name = 'k2')
          || '/' || (select count(*) from app.money_transaction where source_id = 'k2'),
  'true/2500/1', 'retried with the same key, it is booked once');
select is(pg_temp.hint('papa', pg_temp.book_sql('k2', 'lotta', 'gift', 3000, 'Von Oma')), 'money_key_reused',
  'the same key for another booking is refused');
select is(pg_temp.book('k3', 'lotta', 'purchase', 300, 'Buch') ->> 'balance_minor', '2200',
  'a purchase the parents paid lowers the balance');
select is(pg_temp.book('k4', 'lotta', 'payout', 200, 'Kiosk') ->> 'balance_minor', '2000', 'so does a payout');
select is((select string_agg(amount_minor::text, ',' order by amount_minor) from app.money_transaction
            where source_id in ('k3', 'k4')), '-300,-200', 'both stored as negative amounts');
select is(array[pg_temp.hint('papa', pg_temp.book_sql('k5', 'lotta', 'adjustment', -50)),
                pg_temp.hint('papa', pg_temp.book_sql('k5', 'lotta', 'adjustment', 0, 'x')),
                pg_temp.hint('papa', pg_temp.book_sql('k5', 'lotta', 'gift', -50, 'x')),
                pg_temp.hint('papa', pg_temp.book_sql('k5', 'lotta', 'allowance', 50)),
                pg_temp.hint('papa', pg_temp.book_sql('k5', 'lotta', 'gift', 50, repeat('x', 81))),
                pg_temp.hint('papa', pg_temp.book_sql('k5', 'lotta', 'gift', 50, null, pg_temp.today() + 1)),
                pg_temp.hint('papa', pg_temp.book_sql('k5', 'lotta', 'gift', 50, null, pg_temp.today() - 367)),
                pg_temp.hint('papa', pg_temp.book_sql(repeat('k', 81), 'lotta', 'gift', 50)),
                pg_temp.hint('papa', 'select api.pocket_money_book(null, ''{"profile_id":null}''::jsonb)')],
  array_fill('money_invalid'::text, array[9]),
  'an adjustment without a note or of 0, a negative gift, the reason allowance, a long note, a day ahead or more than a year back, a long key, no key');
select is(pg_temp.book('k5', 'lotta', 'adjustment', -50, 'Doppelt gebucht') ->> 'balance_minor', '1950',
  'an adjustment with a note takes a signed amount');
select is(pg_temp.book('k6', 'lotta', 'gift', 100, 'Gestern', pg_temp.today() - 1) ->> 'balance_minor', '2050',
  'a booking may name the day it happened');
select is(pg_temp.hint('papa', pg_temp.book_sql('k7', 'lotta', 'payout', 5000)) || '/' || pg_temp.rows_of('lotta'),
  'money_balance_insufficient/6', 'a payout above the balance is refused and writes nothing');
select is(pg_temp.hint('papa', pg_temp.book_sql('k7', 'lotta', 'purchase', 2051)), 'money_balance_insufficient',
  'so is a purchase');
select is(pg_temp.hint('papa', $$select api.set_setting(null, 'pocket_money.allow_advance', 'true')$$)
          || '/' || (pg_temp.book('k7', 'lotta', 'payout', 5000) ->> 'balance_minor'), 'no error/-2950',
  'with advances allowed, the balance may go below zero');
select is(pg_temp.hint('papa', $$select api.reset_setting(null, 'pocket_money.allow_advance')$$)
          || '/' || pg_temp.hint('papa', pg_temp.book_sql('k8', 'lotta', 'purchase', 1)), 'no error/money_balance_insufficient',
  'and not again once they are off');
select is(pg_temp.book('k8', 'lotta', 'gift', 10000, 'Geburtstag') ->> 'balance_minor', '7050', 'a birthday');
select is(array[pg_temp.hint('opa', pg_temp.book_sql('k9', 'lotta', 'gift', 1)),
                pg_temp.hint('lotta', pg_temp.book_sql('k9', 'lotta', 'gift', 1)),
                pg_temp.hint('ipad', format('select api.pocket_money_book(%L, %L::jsonb)', pg_temp.id('papa'),
                  jsonb_build_object('key', 'k9', 'profile_id', pg_temp.id('lotta'), 'reason', 'gift', 'amount_minor', 1))),
                pg_temp.hint('kiosk', format('select api.pocket_money_book(%L, %L::jsonb)', pg_temp.id('papa'),
                  jsonb_build_object('key', 'k9', 'profile_id', pg_temp.id('lotta'), 'reason', 'gift', 'amount_minor', 1)))],
  array['guardian_required', 'guardian_required', 'guardian_required', 'kiosk_forbidden'],
  'only a guardian books');
select is((pg_temp.call('papa', 'select api.pocket_money(null)') -> 0 ->> 'balance_minor')::bigint, pg_temp.balance('lotta'),
  'a balance is the sum of the child''s rows');
select is(pg_temp.balance('lotta'), 7050::bigint, 'which is 7050');

-- ---- 5. The ledger is append-only -------------------------------------------------------------------------
select pg_temp.act_as_dev('papa');
select is(pg_temp.state('select count(*) from app.money_transaction') || '/'
          || pg_temp.state('update app.money_transaction set amount_minor = 1') || '/'
          || pg_temp.state('delete from app.money_transaction') || '/'
          || pg_temp.state(format('insert into app.money_transaction (household_id, profile_id, amount_minor, reason, source_type, source_id, booked_on) values (%L, %L, 1, ''gift'', ''booking'', ''x'', current_date)', pg_temp.id('hh_a'), pg_temp.id('lotta'))),
  '42501/42501/42501/42501', 'a device reads, changes, deletes and adds no ledger row directly');
select pg_temp.as_service();
select is(pg_temp.state('update app.money_transaction set amount_minor = 1') || '/' || pg_temp.state('delete from app.money_transaction'),
  '42501/42501', 'neither does the service role');
select pg_temp.owner();
select throws_ok($$ update app.money_transaction set amount_minor = 1 where source_id = 'k2' $$, '42501',
  'pocket money ledger is append-only', 'and an update is refused even for the owner');
select pg_temp.act_as_dev('lotta');
select is(pg_temp.state('select count(*) from app.money_request') || '/' || pg_temp.state('select count(*) from app.savings_goal')
          || '/' || pg_temp.state('select count(*) from app.allowance_rule'),
  '42501/42501/42501', 'a child reads no table directly, not even its own rows');
select pg_temp.owner();

-- ---- 6. Who reads what ---------------------------------------------------------------------------------
select is((select jsonb_agg(e ->> 'profile_id') from jsonb_array_elements(pg_temp.call('papa', 'select api.pocket_money(null)')) e),
  jsonb_build_array(pg_temp.id('lotta'), pg_temp.id('mia')), 'a guardian reads every active child''s account');
select is((select array_agg(k order by k) from jsonb_object_keys(pg_temp.call('papa', 'select api.pocket_money(null)') -> 0) k),
  array['balance_minor', 'currency', 'goal', 'profile_id', 'request', 'rule'], 'with balance, currency, rule, goal and request');
select is(((pg_temp.call('papa', 'select api.pocket_money(null)') -> 0 -> 'rule') - 'id' - 'next_on') || jsonb_build_object('currency', pg_temp.call('papa', 'select api.pocket_money(null)') -> 0 -> 'currency'),
  jsonb_build_object('amount_minor', 700, 'cadence', 'weekly', 'weekday', pg_temp.dow(pg_temp.today()), 'month_day', null,
                     'starts_on', pg_temp.today(), 'paused', false, 'currency', 'CHF'),
  'the rule as it was saved, in CHF');
select is(pg_temp.call('papa', 'select api.pocket_money(null)') -> 1 -> 'rule' -> 'month_day', '"last"'::jsonb,
  'Mia''s monthly rule reads "last"');
select is(pg_temp.call('opa', 'select api.pocket_money(null)'), pg_temp.call('papa', 'select api.pocket_money(null)'),
  'another adult reads the same, without booking');
select is((select jsonb_agg(e ->> 'profile_id') from jsonb_array_elements(pg_temp.call('lotta', 'select api.pocket_money(null)')) e),
  jsonb_build_array(pg_temp.id('lotta')), 'a child reads only its own account');
select is((select jsonb_agg(e ->> 'profile_id') from jsonb_array_elements(pg_temp.call('ipad', format('select api.pocket_money(%L)', pg_temp.id('mia')))) e),
  jsonb_build_array(pg_temp.id('mia')), 'at a shared device too');
select is(array[pg_temp.hint('lotta', format('select api.pocket_money_history(null, %L)', pg_temp.id('mia'))),
                pg_temp.hint('ipad', format('select api.pocket_money_history(%L, %L)', pg_temp.id('mia'), pg_temp.id('lotta')))],
  array['money_not_yours', 'money_not_yours'], 'a child reads no sibling''s history');
select is(array[pg_temp.hint('papa', format('select api.pocket_money_history(null, %L)', pg_temp.id('opa'))),
                pg_temp.hint('papa', format('select api.pocket_money_history(null, %L)', pg_temp.id('bkind'))),
                pg_temp.hint('papa', 'select api.pocket_money_history(null, null)')],
  array_fill('money_not_child'::text, array[3]), 'nor anyone the history of an adult or of another household''s child');
select is(jsonb_array_length(pg_temp.call('lotta', format('select api.pocket_money_history(null, %L)', pg_temp.id('lotta'))) -> 'items'),
  pg_temp.rows_of('lotta'), 'a child reads its own history');
select is(array[pg_temp.call('kiosk', 'select api.pocket_money(null)'),
                pg_temp.call('kiosk', format('select api.pocket_money(%L)', pg_temp.id('papa'))),
                pg_temp.call('ipad', 'select api.pocket_money(null)'),
                pg_temp.call('kiosk', format('select api.pocket_money_history(%L, %L)', pg_temp.id('papa'), pg_temp.id('lotta'))) -> 'items'],
  array_fill('[]'::jsonb, array[4]), 'the wall and a shared device with nobody acting read nothing');

-- History in pages, newest first.
create temp table pages (n int primary key, p jsonb);
grant all on pages to public;
insert into pages select 1, pg_temp.call('papa', format('select api.pocket_money_history(null, %L, null, 3)', pg_temp.id('lotta')));
insert into pages select 2, pg_temp.call('papa', format('select api.pocket_money_history(null, %L, %L, 3)', pg_temp.id('lotta'),
  (select p ->> 'next_before' from pages where n = 1)));
insert into pages select 3, pg_temp.call('papa', format('select api.pocket_money_history(null, %L, %L, 3)', pg_temp.id('lotta'),
  (select p ->> 'next_before' from pages where n = 2)));
select is((select string_agg(jsonb_array_length(p -> 'items')::text, ',' order by n) from pages)
          || '/' || coalesce((select p ->> 'next_before' from pages where n = 3), 'end'),
  '3,3,2/end', 'eight rows in pages of three: three pages, the last one ends');
select is((select jsonb_agg(i -> 'id' order by n, o) from pages, jsonb_array_elements(p -> 'items') with ordinality x(i, o)),
  (select jsonb_agg(to_jsonb(id) order by booked_on desc, created_at desc, id desc) from app.money_transaction
    where profile_id = pg_temp.id('lotta')), 'every row once, newest day first');
select is((select array_agg(k order by k) from pages, jsonb_array_elements(p -> 'items') i, jsonb_object_keys(i) k
            where i ->> 'reason' = 'gift' and i ->> 'note' = 'Von Oma'),
  array['amount_minor', 'booked_on', 'created_at', 'created_by_profile_id', 'id', 'note', 'reason', 'request_id'],
  'an item names its amount, reason, note, day, time and who booked it');
select is(pg_temp.hint('papa', format('select api.pocket_money_history(null, %L, %L)', pg_temp.id('mia'),
            (select p ->> 'next_before' from pages where n = 1))), 'money_invalid', 'a cursor of another child is refused');

-- ---- 7. Requests and decisions -------------------------------------------------------------------------
select is(array[pg_temp.hint('opa', 'select api.pocket_money_request(null, 100)'),
                pg_temp.hint('papa', 'select api.pocket_money_request(null, 100)'),
                pg_temp.hint('kiosk', format('select api.pocket_money_request(%L, 100)', pg_temp.id('lotta'))),
                pg_temp.hint('lotta', 'select api.pocket_money_request(null, 0)'),
                pg_temp.hint('lotta', 'select api.pocket_money_request(null, 100000001)'),
                pg_temp.hint('lotta', format('select api.pocket_money_request(null, 100, %L)', repeat('x', 81))),
                pg_temp.hint('lotta', 'select api.pocket_money_request(null, 7051)')],
  array['money_not_yours', 'money_not_yours', 'kiosk_forbidden', 'money_invalid', 'money_invalid', 'money_invalid',
        'money_balance_insufficient'],
  'only a child asks, not on the wall, for 1 to the balance, with a note of up to 80 characters');
insert into ids select 'r1', (pg_temp.call('lotta', $$select api.pocket_money_request(null, 1200, ' Kiosk ')$$) ->> 'id')::uuid;
select is((select status || '|' || amount_minor || '|' || note from app.money_request where id = pg_temp.id('r1')),
  'requested|1200|Kiosk', 'Lotta asks for 12 Fr. for the kiosk');
select is(pg_temp.hint('lotta', 'select api.pocket_money_request(null, 100)'), 'money_request_open', 'one open request at a time');
select is((pg_temp.call('lotta', 'select api.pocket_money(null)') -> 0 -> 'request') - 'requested_at',
  jsonb_build_object('id', pg_temp.id('r1'), 'amount_minor', 1200, 'note', 'Kiosk'), 'her account shows the open request');
select is(pg_temp.notice('papa', 'money_request') - 'at' - 'key',
  jsonb_build_object('kind', 'money_request', 'name', 'Lotta', 'device_id', null, 'profile_id', pg_temp.id('lotta'),
    'data', jsonb_build_object('request_id', pg_temp.id('r1'), 'amount_minor', 1200, 'currency', 'CHF', 'note', 'Kiosk')),
  'Papa gets a notice with the amount');
select is(pg_temp.kinds('opa') || '|' || pg_temp.kinds('lotta') || '|' || pg_temp.kinds('kiosk', 'papa')
          || '|' || pg_temp.kinds('ipad', 'papa'), '|||',
  'no notice for another adult, the child, the wall, or Papa at a shared device without the PIN');
select is(pg_temp.hint('papa', format($$select api.set_setting(null, 'notify.pocket_money_request', 'false', %L)$$, pg_temp.id('papa')))
          || '/' || pg_temp.kinds('papa'), 'no error/', 'Papa switches the request notice off for himself');
select pg_temp.hint('papa', format($$select api.reset_setting(null, 'notify.pocket_money_request', %L)$$, pg_temp.id('papa')));
select is(pg_temp.hint('papa', format('select api.notice_dismiss(null, %L)', pg_temp.notice('papa', 'money_request') ->> 'key'))
          || '/' || pg_temp.kinds('papa'), 'no error/', 'and on again, the notice is dismissed');
select is(pg_temp.call('lotta', 'select api.pocket_money_withdraw(null)'), jsonb_build_object('id', pg_temp.id('r1')),
  'Lotta takes her request back');
select is((select status from app.money_request where id = pg_temp.id('r1')) || '/'
          || pg_temp.hint('lotta', 'select api.pocket_money_withdraw(null)') || '/'
          || pg_temp.hint('papa', format('select api.pocket_money_decide(null, %L, true, null)', pg_temp.id('r1'))),
  'withdrawn/money_request_not_found/money_request_not_open', 'once, and it can no longer be decided');

insert into ids select 'r2', (pg_temp.call('lotta', $$select api.pocket_money_request(null, 1200, 'Kiosk')$$) ->> 'id')::uuid;
select is(array[pg_temp.hint('ipad', format('select api.pocket_money_decide(%L, %L, true, null)', pg_temp.id('papa'), pg_temp.id('r2'))),
                pg_temp.hint('opa', format('select api.pocket_money_decide(null, %L, true, null)', pg_temp.id('r2'))),
                pg_temp.hint('lotta', format('select api.pocket_money_decide(null, %L, true, null)', pg_temp.id('r2'))),
                pg_temp.hint('kiosk', format('select api.pocket_money_decide(%L, %L, true, null)', pg_temp.id('papa'), pg_temp.id('r2'))),
                pg_temp.hint('papa', format('select api.pocket_money_decide(null, %L, false, null)', pg_temp.id('r2'))),
                pg_temp.hint('papa', format('select api.pocket_money_decide(null, %L, false, %L)', pg_temp.id('r2'), repeat('x', 121))),
                pg_temp.hint('papa', format('select api.pocket_money_decide(null, %L, null, null)', pg_temp.id('r2'))),
                pg_temp.hint('papa', format('select api.pocket_money_decide(null, %L, true, null)', gen_random_uuid()))],
  array['guardian_required', 'guardian_required', 'guardian_required', 'kiosk_forbidden', 'money_reason_required',
        'money_invalid', 'money_invalid', 'money_request_not_found'],
  'deciding needs a guardian with the PIN at a shared device, never the wall, a reason to decline, a request');
select is((select status from app.money_request where id = pg_temp.id('r2')) || '/' || pg_temp.rows_of('lotta'),
  'requested/8', 'none of those decided or booked anything');
update app.device set guardian_verified_until = now() + interval '5 minutes', guardian_verified_profile = pg_temp.id('papa')
 where id = (select dev from devs where name = 'ipad');
insert into snap select 'r2', pg_temp.call('ipad', format('select api.pocket_money_decide(%L, %L, true, null)', pg_temp.id('papa'), pg_temp.id('r2')));
select is((select v - 'transaction_id' from snap where name = 'r2'), jsonb_build_object('id', pg_temp.id('r2'), 'status', 'approved'),
  'with the PIN, Papa confirms at the shared device');
-- (decided an hour ago, so the next decision is the latest)
update app.money_request set decided_at = decided_at - interval '1 hour' where id = pg_temp.id('r2');
select is((select jsonb_build_array(amount_minor, reason, note, source_type, source_id, created_by_profile_id)
             from app.money_transaction where id = (select (v ->> 'transaction_id')::uuid from snap where name = 'r2')),
  jsonb_build_array(-1200, 'payout', 'Kiosk', 'request', pg_temp.id('r2'), pg_temp.id('papa')),
  'which books the payout in the same step');
select is(pg_temp.hint('papa', format('select api.pocket_money_decide(null, %L, false, ''Nein'')', pg_temp.id('r2')))
          || '/' || (select count(*) from app.money_transaction where source_type = 'request' and source_id = pg_temp.id('r2')::text),
  'money_request_not_open/1', 'a decided request is decided once and booked once');
select is(pg_temp.balance('lotta'), 5850::bigint, 'the balance went down by 12 Fr.');
select is((pg_temp.notice('lotta', 'money_decided') -> 'data') - 'request_id',
  '{"status":"approved","amount_minor":1200,"currency":"CHF","reason":null}'::jsonb, 'Lotta is told that it was confirmed');
select is(pg_temp.hint('lotta', format('select api.notice_dismiss(null, %L)', pg_temp.notice('lotta', 'money_decided') ->> 'key'))
          || '/' || pg_temp.kinds('lotta'), 'no error/', 'and dismisses the notice');
insert into ids select 'r3', (pg_temp.call('lotta', 'select api.pocket_money_request(null, 500)') ->> 'id')::uuid;
select is(pg_temp.call('papa', format($$select api.pocket_money_decide(null, %L, false, '  Nicht diese Woche ')$$, pg_temp.id('r3'))) - 'id',
  '{"status":"declined","transaction_id":null}'::jsonb, 'Papa declines the next one with a reason');
select is((pg_temp.notice('lotta', 'money_decided') ->> 'key') || '|' || (pg_temp.notice('lotta', 'money_decided') #>> '{data,reason}')
          || '|' || (pg_temp.notice('lotta', 'money_decided') ->> 'name') || '|' || pg_temp.rows_of('lotta'),
  'money_decided:' || pg_temp.id('r3') || '|Nicht diese Woche|Papa|9', 'Lotta reads why and from whom; nothing was booked');
-- Approval checks the balance again: a purchase came in between.
insert into ids select 'r4', (pg_temp.call('lotta', 'select api.pocket_money_request(null, 5850)') ->> 'id')::uuid;
select pg_temp.book('k10', 'lotta', 'purchase', 100, 'Heft');
select is(pg_temp.hint('papa', format('select api.pocket_money_decide(null, %L, true, null)', pg_temp.id('r4'))),
  'money_balance_insufficient', 'confirming more than the balance is refused');
select is(pg_temp.hint('papa', $$select api.set_setting(null, 'pocket_money.allow_advance', 'true')$$) || '/'
          || (pg_temp.call('papa', format('select api.pocket_money_decide(null, %L, true, null)', pg_temp.id('r4'))) ->> 'status'),
  'no error/approved', 'unless advances are allowed');
select is(pg_temp.balance('lotta'), -100::bigint, 'then the balance goes below zero');
select pg_temp.hint('papa', $$select api.reset_setting(null, 'pocket_money.allow_advance')$$);
select pg_temp.book('k11', 'lotta', 'gift', 3100, 'Götti');

-- ---- 8. The savings goal ---------------------------------------------------------------------------------
select is(pg_temp.call('lotta', $$select api.savings_goal_save(null, '{"title":" Lego-Set ","price_minor":4000,"icon_key":"gift"}')$$) ->> 'reached_at',
  null, 'Lotta saves for a Lego set (40 Fr.; she has 30)');
insert into ids select 'goal1', id from app.savings_goal where profile_id = pg_temp.id('lotta');
select is((pg_temp.call('lotta', 'select api.pocket_money(null)') -> 0 -> 'goal') - 'id' - 'reached_at',
  '{"title":"Lego-Set","price_minor":4000,"icon_key":"gift","progress_permille":750,"remaining_minor":1000}'::jsonb,
  'her account shows the goal, three quarters there, 10 Fr. to go');
select is(pg_temp.call('lotta', $$select api.savings_goal_save(null, '{"title":"Lego-Set","price_minor":4500,"icon_key":"gift"}')$$) ->> 'id',
  pg_temp.id('goal1')::text, 'saving again changes the open goal');
select is(array[pg_temp.hint('lotta', format('select api.savings_goal_save(null, %L::jsonb)', jsonb_build_object('profile_id', pg_temp.id('mia'), 'title', 'Ball', 'price_minor', 100))),
                pg_temp.hint('lotta', format('select api.savings_goal_close(null, %L)', pg_temp.id('mia'))),
                pg_temp.hint('opa', format('select api.savings_goal_save(null, %L::jsonb)', jsonb_build_object('profile_id', pg_temp.id('mia'), 'title', 'Ball', 'price_minor', 100))),
                pg_temp.hint('opa', $$select api.savings_goal_save(null, '{"title":"Ball","price_minor":100}')$$),
                pg_temp.hint('kiosk', format('select api.savings_goal_save(%L, ''{"title":"Ball","price_minor":100}'')', pg_temp.id('lotta'))),
                pg_temp.hint('papa', format('select api.savings_goal_save(null, %L::jsonb)', jsonb_build_object('profile_id', pg_temp.id('bkind'), 'title', 'Ball', 'price_minor', 100)))],
  array['money_not_yours', 'money_not_yours', 'guardian_required', 'money_not_child', 'kiosk_forbidden', 'money_not_child'],
  'a goal is the child''s own or a guardian''s for a child of the household');
select is(array(select pg_temp.hint('lotta', format('select api.savings_goal_save(null, %L::jsonb)', x))
                  from unnest(array['{"title":"","price_minor":100}', format('{"title":"%s","price_minor":100}', repeat('x', 61)),
                                    '{"title":"Ball","price_minor":0}', '{"title":"Ball","price_minor":100,"icon_key":"Bad Key"}',
                                    '{"title":"Ball"}', '{"title":"Ball","price_minor":100,"profile_id":"me"}']) x),
  array_fill('money_invalid'::text, array[6]), 'a title of 1 to 60 characters, a price, a picture key as events have it');
select is(pg_temp.call('papa', format('select api.savings_goal_save(null, %L::jsonb)', jsonb_build_object('profile_id', pg_temp.id('mia'),
            'title', 'Velo', 'price_minor', 900))) ->> 'reached_at' is not null, true,
  'Papa sets a goal for Mia that her balance reaches already: reached at once');
select throws_ok(format($$ insert into app.savings_goal (household_id, profile_id, title, price_minor) values (%L, %L, 'Zwei', 1) $$,
  pg_temp.id('hh_a'), pg_temp.id('lotta')), '23505', null, 'one open goal per child, also for the owner');
select is(pg_temp.book('k12', 'lotta', 'gift', 1000) ->> 'balance_minor', '4000', 'a gift, still 5 Fr. short');
select is((select reached_at from app.savings_goal where id = pg_temp.id('goal1')), null, 'not reached yet');
select pg_temp.book('k13', 'lotta', 'gift', 600);
insert into snap select 'reached', to_jsonb((select reached_at from app.savings_goal where id = pg_temp.id('goal1')));
select is((select v from snap where name = 'reached') is distinct from 'null'::jsonb, true, 'the booking that reaches the price marks the goal');
select pg_temp.book('k14', 'lotta', 'payout', 1000);
select pg_temp.book('k15', 'lotta', 'gift', 2000);
select is(to_jsonb((select reached_at from app.savings_goal where id = pg_temp.id('goal1'))), (select v from snap where name = 'reached'),
  'below and above the price again: it was reached once');
select is(pg_temp.call('lotta', 'select api.pocket_money(null)') -> 0 -> 'goal' ->> 'progress_permille', '1000', 'the bar is full');
select is(pg_temp.call('lotta', 'select api.savings_goal_close(null)'), jsonb_build_object('id', pg_temp.id('goal1')),
  'Lotta closes the goal (bought)');
select is(pg_temp.hint('lotta', 'select api.savings_goal_close(null)'), 'money_goal_not_found', 'with no open goal');
select is(pg_temp.hint('lotta', $$select api.savings_goal_save(null, '{"title":"Pferd","price_minor":99999}')$$), 'no error',
  'and she saves for the next one');

-- The wall shows the goal's bar, never an amount, once a guardian allows it.
select is(pg_temp.hint('papa', $$select api.set_setting(null, 'pocket_money.on_wall', 'true')$$), 'no error',
  'Papa lets the wall show the goals');
select is(pg_temp.call('kiosk', 'select api.pocket_money(null)'),
  jsonb_build_array(
    jsonb_build_object('profile_id', pg_temp.id('lotta'), 'goal', jsonb_build_object('title', 'Pferd', 'icon_key', null,
      'progress_permille', (pg_temp.balance('lotta') * 1000 / 99999))),
    jsonb_build_object('profile_id', pg_temp.id('mia'), 'goal', jsonb_build_object('title', 'Velo', 'icon_key', null, 'progress_permille', 1000))),
  'the wall reads each child''s goal and its progress, and nothing else');
select is(pg_temp.call('kiosk', format('select api.pocket_money_history(%L, %L)', pg_temp.id('lotta'), pg_temp.id('lotta'))) -> 'items',
  '[]'::jsonb, 'and no history');

-- ---- 9. Another household, a revoked device, an anonymous caller -------------------------------------
select is(pg_temp.call('bea', 'select api.pocket_money(null)'), '[]'::jsonb, 'household B has the module off: it reads nothing');
insert into app.household_setting (household_id, key, value) values (pg_temp.id('hh_b'), 'module.pocket_money', 'true');
select is(pg_temp.hint('bea', $$select api.set_setting(null, 'pocket_money.currency', '"GBP"')$$), 'no error',
  'B, on and without a booking, chooses its currency');
select is(array[pg_temp.hint('bea', format('select api.allowance_save(null, %L::jsonb)', jsonb_build_object('profile_id', pg_temp.id('lotta'), 'amount_minor', 1, 'cadence', 'weekly', 'weekday', 1))),
                pg_temp.hint('bea', format('select api.allowance_pause(null, %L, true)', pg_temp.id('lotta'))),
                pg_temp.hint('bea', format('select api.pocket_money_book(null, %L::jsonb)', jsonb_build_object('key', 'b1', 'profile_id', pg_temp.id('lotta'), 'reason', 'gift', 'amount_minor', 1))),
                pg_temp.hint('bea', format('select api.savings_goal_save(null, %L::jsonb)', jsonb_build_object('profile_id', pg_temp.id('lotta'), 'title', 'x', 'price_minor', 1))),
                pg_temp.hint('bea', format('select api.savings_goal_close(null, %L)', pg_temp.id('lotta'))),
                pg_temp.hint('bea', format('select api.pocket_money_history(null, %L)', pg_temp.id('lotta'))),
                pg_temp.hint('bea', format('select api.pocket_money_decide(null, %L, true, null)', pg_temp.id('r3')))],
  array['money_not_child', 'money_not_child', 'money_not_child', 'money_not_child', 'money_not_child', 'money_not_child',
        'money_request_not_found'],
  'another household reaches no child, no account and no request of A');
select is(pg_temp.call('bea', 'select api.pocket_money(null)'),
  jsonb_build_array(jsonb_build_object('profile_id', pg_temp.id('bkind'), 'balance_minor', 0, 'currency', 'GBP', 'rule', null,
                                       'goal', null, 'request', null)),
  'and reads only its own child, in its own currency');
select is(pg_temp.kinds('bea'), '', 'nor sees A''s requests');
select is(array[pg_temp.hint('papa_old', 'select api.pocket_money(null)'),
                pg_temp.hint('papa_old', format('select api.pocket_money_history(null, %L)', pg_temp.id('lotta'))),
                pg_temp.hint('papa_old', pg_temp.rule_sql(jsonb_build_object('profile_id', pg_temp.id('lotta'), 'amount_minor', 1, 'cadence', 'weekly', 'weekday', 1))),
                pg_temp.hint('papa_old', format('select api.allowance_pause(null, %L, true)', pg_temp.id('lotta'))),
                pg_temp.hint('papa_old', pg_temp.book_sql('o1', 'lotta', 'gift', 1)),
                pg_temp.hint('papa_old', format('select api.pocket_money_decide(null, %L, true, null)', pg_temp.id('r3'))),
                pg_temp.hint('papa_old', 'select api.pocket_money_request(null, 1)'),
                pg_temp.hint('papa_old', 'select api.pocket_money_withdraw(null)'),
                pg_temp.hint('papa_old', $$select api.savings_goal_save(null, '{"title":"x","price_minor":1}')$$),
                pg_temp.hint('papa_old', 'select api.savings_goal_close(null)')],
  array_fill('device_revoked'::text, array[10]), 'a revoked device reads and writes nothing');
select is(array[pg_temp.hint('ipad', 'select api.pocket_money_request(null, 1)'),
                pg_temp.hint('ipad', pg_temp.rule_sql('{}'))],
  array['actor_required', 'actor_required'], 'a shared device must say who acts to write');
set local role anon;
select is(array[pg_temp.state('select api.pocket_money(null)'),
                pg_temp.state(format('select api.pocket_money_history(null, %L)', gen_random_uuid())),
                pg_temp.state('select api.allowance_save(null, ''{}'')'),
                pg_temp.state(format('select api.allowance_pause(null, %L, true)', gen_random_uuid())),
                pg_temp.state('select api.pocket_money_book(null, ''{}'')'),
                pg_temp.state(format('select api.pocket_money_decide(null, %L, true, null)', gen_random_uuid())),
                pg_temp.state('select api.pocket_money_request(null, 1)'),
                pg_temp.state('select api.pocket_money_withdraw(null)'),
                pg_temp.state('select api.savings_goal_save(null, ''{}'')'),
                pg_temp.state('select api.savings_goal_close(null)'),
                pg_temp.state('select api.pocket_money_nightly()'),
                pg_temp.state('select count(*) from app.money_transaction')],
  array_fill('42501'::text, array[12]), 'an anonymous caller may call none of the functions and read no table');
select pg_temp.owner();
select pg_temp.act_as_dev('papa');
select is(pg_temp.state('select api.pocket_money_nightly()'), '42501', 'a device cannot run the allowance job');
select pg_temp.owner();

-- ---- 10. The currency is fixed by the first booking ------------------------------------------------------
select is(array[pg_temp.hint('papa', $$select api.set_setting(null, 'pocket_money.currency', '"EUR"')$$),
                pg_temp.hint('papa', $$select api.reset_setting(null, 'pocket_money.currency')$$),
                pg_temp.hint('papa', $$select api.set_setting(null, 'pocket_money.currency', '"CHF"')$$)],
  array['money_currency_locked', 'money_currency_locked', 'no error'],
  'after the first booking the currency can neither be changed nor reset (the same value again is fine)');
update app.household_setting set value = '"DE-BY"' where household_id = pg_temp.id('hh_a') and key = 'household.region';
select is(app.money_currency(pg_temp.id('hh_a')), 'CHF', 'a family that moves keeps its accounts'' currency');

-- ---- 11. The allowance job -------------------------------------------------------------------------------
-- Ida gets 3 Fr. each week on tomorrow's weekday since three weeks; the server was off since.
select pg_temp.child('ida', 'hh_a');
insert into app.allowance_rule (household_id, profile_id, amount_minor, cadence, weekday, starts_on, booked_through)
  values (pg_temp.id('hh_a'), pg_temp.id('ida'), 300, 'weekly', pg_temp.dow(pg_temp.today() + 1), pg_temp.today() - 21,
          pg_temp.today() - 22);
-- Nino gets 2 Fr. on today's weekday from today on; the job has not run today yet.
select pg_temp.child('nino', 'hh_a');
insert into app.allowance_rule (household_id, profile_id, amount_minor, cadence, weekday, starts_on, booked_through)
  values (pg_temp.id('hh_a'), pg_temp.id('nino'), 200, 'weekly', pg_temp.dow(pg_temp.today()), pg_temp.today(), pg_temp.today() - 1);
-- Two families around the date line: Kiritimati (UTC+14) is always at least a day ahead of
-- Pago Pago (UTC-11). Both give from Kiritimati's today on, on its weekday.
insert into app.household (name, timezone) values ('K', 'Pacific/Kiritimati'), ('P', 'Pacific/Pago_Pago');
insert into ids select lower(name) || '_hh', id from app.household where name in ('K', 'P');
insert into app.household_setting (household_id, key, value)
  select pg_temp.id(n), 'module.pocket_money', 'true' from unnest(array['k_hh', 'p_hh']) n;
select pg_temp.child('kim', 'k_hh');
select pg_temp.child('pia', 'p_hh');
create temp table k_today as select (now() at time zone 'Pacific/Kiritimati')::date d;
grant all on k_today to public;
insert into app.allowance_rule (household_id, profile_id, amount_minor, cadence, weekday, starts_on, booked_through)
  select pg_temp.id(hh), pg_temp.id(c), 100, 'weekly', pg_temp.dow(d), d, d - 1
    from k_today, (values ('k_hh', 'kim'), ('p_hh', 'pia')) v(hh, c);
-- B: an allowance from today on, then B switches the module off with a week to catch up.
select pg_temp.call('bea', format('select api.allowance_save(null, %L::jsonb)', jsonb_build_object('profile_id', pg_temp.id('bkind'),
  'amount_minor', 100, 'cadence', 'weekly', 'weekday', pg_temp.dow(pg_temp.today()))));
update app.allowance_rule set booked_through = pg_temp.today() - 8 where profile_id = pg_temp.id('bkind');
select is(pg_temp.hint('bea', $$select api.set_setting(null, 'module.pocket_money', 'false')$$), 'no error', 'B switches the module off');
-- Lotta's allowance is paused, and the server was off for two weeks of it.
select is(pg_temp.call('papa', format('select api.allowance_pause(null, %L, true)', pg_temp.id('lotta'))) - 'id' - 'next_on',
  '{"paused":true,"booked":0}'::jsonb, 'Papa pauses Lotta''s allowance');
update app.allowance_rule set booked_through = pg_temp.today() - 15 where profile_id = pg_temp.id('lotta');
insert into snap select 'rows_before_job', jsonb_build_object('lotta', pg_temp.rows_of('lotta'), 'bkind', pg_temp.rows_of('bkind'));

select is(app.pocket_money_book_due() - 'households', '{"booked":5,"failed":0}'::jsonb,
  'the job books five allowances and no household fails');
select is((select string_agg(booked_on::text, ',' order by booked_on) from app.money_transaction where profile_id = pg_temp.id('ida')),
  concat_ws(',', pg_temp.today() - 20, pg_temp.today() - 13, pg_temp.today() - 6),
  'three missed weeks: three rows, one for each missed day');
select is((select string_agg(booked_on || ':' || amount_minor, ',') from app.money_transaction where profile_id = pg_temp.id('nino')),
  pg_temp.today() || ':200', 'on its day: Nino''s allowance');
select is((select string_agg(booked_on::text, ',') from app.money_transaction where profile_id = pg_temp.id('kim')),
  (select d::text from k_today), 'in Kiritimati it is Kim''s day already');
select is(pg_temp.rows_of('pia'), 0, 'in Pago Pago, still the day before, Pia''s allowance has not begun');
select is(jsonb_build_object('lotta', pg_temp.rows_of('lotta'), 'bkind', pg_temp.rows_of('bkind')),
  (select v from snap where name = 'rows_before_job'), 'a paused rule and a household with the module off book nothing');
select is((select booked_through from app.allowance_rule where profile_id = pg_temp.id('lotta')), pg_temp.today(),
  'the paused rule is settled up to today: its paused days are never caught up');
select is((select booked_through from app.allowance_rule where profile_id = pg_temp.id('bkind')), pg_temp.today() - 8,
  'household B''s rule is left as it was');
select is(app.pocket_money_book_due() - 'households', '{"booked":0,"failed":0}'::jsonb, 'run twice the same day, it books nothing more');
select pg_temp.as_service();
select is(api.pocket_money_nightly() - 'households', '{"booked":0,"failed":0}'::jsonb, 'nor through the service role');
select pg_temp.owner();

-- Resuming does not catch up the paused weeks either.
update app.allowance_rule set booked_through = pg_temp.today() - 15 where profile_id = pg_temp.id('lotta');
select is(pg_temp.call('papa', format('select api.allowance_pause(null, %L, false)', pg_temp.id('lotta'))) ->> 'paused', 'false',
  'Papa resumes Lotta''s allowance');
select is((select count(*)::int from app.money_transaction where profile_id = pg_temp.id('lotta') and reason = 'allowance'
             and booked_on between pg_temp.today() - 14 and pg_temp.today() - 1), 0,
  'and the weeks it was paused stay unbooked');
select is(pg_temp.hint('papa', format('select api.allowance_pause(null, %L, true)', pg_temp.id('mia'))) || '/'
          || pg_temp.hint('papa', format('select api.allowance_pause(null, %L, true)', pg_temp.id('ida'))),
  'no error/no error', 'any rule can be paused');
select is(pg_temp.hint('papa', format('select api.allowance_pause(null, %L, true)', pg_temp.id('ex'))) || '/'
          || pg_temp.hint('papa', format('select api.allowance_pause(null, %L, null)', pg_temp.id('mia'))),
  'money_not_child/money_invalid', 'a child who left has no rule to pause; paused must be said');
select pg_temp.child('noah', 'hh_a');
select is(pg_temp.hint('papa', format('select api.allowance_pause(null, %L, true)', pg_temp.id('noah'))),
  'money_rule_not_found', 'a child without a rule has nothing to pause');

-- B on again: the week it was off is not caught up.
select is(pg_temp.hint('bea', $$select api.set_setting(null, 'module.pocket_money', 'true')$$) || '/'
          || (app.pocket_money_book_due() ->> 'booked') || '/' || pg_temp.rows_of('bkind'),
  'no error/0/1', 'B switches it on again: the week it was off is not booked');

-- A deleted household is skipped.
update app.allowance_rule set booked_through = booked_through - 1
 where household_id = pg_temp.id('k_hh');
update app.household set deleted_at = now() where id = pg_temp.id('k_hh');
select is((app.pocket_money_book_due() ->> 'booked') || '/' || pg_temp.rows_of('kim'), '0/1', 'a deleted household is skipped');

-- The month's last day, in February and in a leap year (the rule settled by itself).
select pg_temp.child('fiona', 'hh_a');
insert into app.allowance_rule (household_id, profile_id, amount_minor, cadence, month_last, starts_on, booked_through)
  values (pg_temp.id('hh_a'), pg_temp.id('fiona'), 1000, 'monthly', true, '2027-01-01', '2027-01-31');
select is(app.allowance_settle((select id from app.allowance_rule where profile_id = pg_temp.id('fiona')), '2027-03-01'), 1,
  'a monthly rule on the last day books February once');
select is((select string_agg(booked_on::text, ',') from app.money_transaction where profile_id = pg_temp.id('fiona')),
  '2027-02-28', 'on the 28th');
select is(app.allowance_settle((select id from app.allowance_rule where profile_id = pg_temp.id('fiona')), '2028-03-01'), 12,
  'a year later: twelve months');
select is((select max(booked_on) from app.money_transaction where profile_id = pg_temp.id('fiona')), '2028-02-29'::date,
  'the last on the 29th of a leap year''s February');
select is((select count(distinct booked_on)::int from app.money_transaction where profile_id = pg_temp.id('fiona')
             and extract(day from booked_on + 1) = 1), 13, 'each one on its month''s last day');

-- ---- 12. The export --------------------------------------------------------------------------------------
select is((select jsonb_object_agg(t, jsonb_array_length(pg_temp.call('papa',
             format('select api.household_export_page(null, %L, null, 1000)', t)) -> 'rows'))
             from unnest(array['allowance_rule', 'money_transaction', 'money_request', 'savings_goal']) t),
  jsonb_build_object('allowance_rule', (select count(*) from app.allowance_rule where household_id = pg_temp.id('hh_a')),
                     'money_transaction', (select count(*) from app.money_transaction where household_id = pg_temp.id('hh_a')),
                     'money_request', (select count(*) from app.money_request where household_id = pg_temp.id('hh_a')),
                     'savings_goal', (select count(*) from app.savings_goal where household_id = pg_temp.id('hh_a'))),
  'the export carries every rule, booking, request and goal of the household');

-- ---- 13. Off again, on again -------------------------------------------------------------------------------
insert into ids select 'r5', (pg_temp.call('lotta', 'select api.pocket_money_request(null, 100)') ->> 'id')::uuid;
insert into snap select 'accounts_on', pg_temp.call('papa', 'select api.pocket_money(null)');
insert into snap select 'kept', jsonb_build_array((select count(*) from app.allowance_rule), (select count(*) from app.money_transaction),
  (select count(*) from app.money_request), (select count(*) from app.savings_goal));
select is(pg_temp.hint('papa', $$select api.set_setting(null, 'module.pocket_money', 'false')$$), 'no error', 'Papa switches pocket money off');
select is(array[pg_temp.call('papa', 'select api.pocket_money(null)'), pg_temp.call('lotta', 'select api.pocket_money(null)'),
                pg_temp.call('kiosk', 'select api.pocket_money(null)'),
                pg_temp.call('papa', format('select api.pocket_money_history(null, %L)', pg_temp.id('lotta'))) -> 'items'],
  array_fill('[]'::jsonb, array[4]), 'off: nobody reads an account');
select is(pg_temp.kinds('papa') || '|' || pg_temp.kinds('lotta'), '|', 'off: no notice, though a request is open');
select is(array[pg_temp.hint('papa', pg_temp.book_sql('k20', 'lotta', 'gift', 1)),
                pg_temp.hint('lotta', 'select api.pocket_money_withdraw(null)'),
                pg_temp.hint('papa', format('select api.pocket_money_decide(null, %L, true, null)', pg_temp.id('r5')))],
  array_fill('module_off'::text, array[3]), 'off: nothing is written');
select is(jsonb_build_array((select count(*) from app.allowance_rule), (select count(*) from app.money_transaction),
  (select count(*) from app.money_request), (select count(*) from app.savings_goal)), (select v from snap where name = 'kept'),
  'off: every row is kept');
select is(jsonb_array_length(pg_temp.call('papa', $$select api.household_export_page(null, 'money_transaction', null, 1000)$$) -> 'rows'),
  (select count(*)::int from app.money_transaction where household_id = pg_temp.id('hh_a')), 'off: the export still carries the ledger');
select throws_ok(format($$ insert into app.money_transaction (household_id, profile_id, amount_minor, reason, source_type, source_id, booked_on)
                          values (%L, %L, 1, 'gift', 'booking', 'job', current_date) $$, pg_temp.id('hh_a'), pg_temp.id('lotta')),
  'P0001', 'WW-MOD-001 module pocket_money is switched off', 'off: not even the owner books for the household');
select is(pg_temp.hint('papa', $$select api.set_setting(null, 'module.pocket_money', 'true')$$), 'no error', 'on again');
select is(pg_temp.call('papa', 'select api.pocket_money(null)'), (select v from snap where name = 'accounts_on'),
  'on again: every account is back as it was');
select is(pg_temp.notice('papa', 'money_request') #>> '{data,request_id}', pg_temp.id('r5')::text, 'and the open request''s notice');

-- ---- 14. Deleting a child, a guardian and households ---------------------------------------------------
select lives_ok(format('delete from app.profile where id = %L', pg_temp.id('mia')), 'a child can be removed');
select is((select count(*)::int from app.allowance_rule where profile_id = pg_temp.id('mia'))
          + (select count(*)::int from app.money_transaction where profile_id = pg_temp.id('mia'))
          + (select count(*)::int from app.savings_goal where profile_id = pg_temp.id('mia')), 0,
  'her rule, bookings and goal go with her');
select is(pg_temp.balance('lotta') <> 0 and pg_temp.rows_of('lotta') > 0, true, 'her sister''s account stays');
with ins as (insert into app.profile (household_id, display_name, role) values (pg_temp.id('hh_a'), 'Mama', 'guardian') returning id)
insert into ids select 'mama', id from ins;
insert into app.money_transaction (household_id, profile_id, amount_minor, reason, note, source_type, source_id, booked_on, created_by_profile_id)
  values (pg_temp.id('hh_a'), pg_temp.id('lotta'), 100, 'gift', 'Von Mama', 'booking', 'mama-1', pg_temp.today(), pg_temp.id('mama'));
select lives_ok(format('delete from app.profile where id = %L', pg_temp.id('mama')), 'a guardian who booked can be removed');
select is((select coalesce(created_by_profile_id::text, 'nobody') || '|' || amount_minor from app.money_transaction where source_id = 'mama-1'),
  'nobody|100', 'her booking stays, without her name');
select lives_ok(format('delete from app.household where id = %L', pg_temp.id('hh_a')), 'a household with pocket money on can be deleted');
select is((select count(*)::int from app.money_transaction where household_id = pg_temp.id('hh_a'))
          + (select count(*)::int from app.money_request where household_id = pg_temp.id('hh_a')),
  0, 'and its accounts go with it');
update app.household_setting set value = 'false' where household_id = pg_temp.id('hh_b') and key = 'module.pocket_money';
select lives_ok(format('delete from app.household where id = %L', pg_temp.id('hh_b')), 'and one with pocket money off');

select * from finish();
rollback;
