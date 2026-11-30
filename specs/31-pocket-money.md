# 31 — Pocket money: an account per child, held by the parents

*Added 2026-11-30 (issue #346). A module in the sense of [ADR-024](adr/ADR-024-modules.md),
switch `module.pocket_money`, off by default. Server: migration
`20261201100000_pocket_money.sql` (pgTAP 390), feature flag `pocket-money`, the fifth scheduled
job `wuselwall-pocket-money`. App: `app/lib/features/pocket_money/` (so far only the module's
manifest; the screens are listed under [What the app still builds](#what-the-app-still-builds)).*

## What it is

A family keeps each child's pocket money in WuselWall. The parents hold the money, the app
holds the account: what the parents owe the child. The allowance is booked on its day by
itself; a child sees what it has and what it saves for and asks for a payout; a guardian
confirms, and books gifts, purchases and corrections.

Decided by the owner on 2026-11-29:

- **Separate from Ämtli points.** Nothing converts, in either direction: points are not money
  (Q6 in [14](14-open-questions.md) stays as decided). The module requires and uses no other.
- **An account held by the parents**, not a payment log and no pots.
- **A child sees its account and asks**; only guardians book.
- **One savings goal per child** in the first version.

## What it is not

- **Not budgeting.** [01](01-vision-and-scope.md) and P8 of [23](23-roadmap-after-alpha.md)
  keep family budgeting out. A child's account with a handful of bookings a month: no
  categories, no reports, no family expenses.
- **No real money moves.** No bank, no card, no payment provider. Paying out happens in cash
  or however the family does it.
- **No pay for chores.** No screen of this module mentions points.
- **No comparison between siblings.** A child reads only its own account.

## Who does what

| Who | May |
|---|---|
| A guardian (`app.require_guardian`: on a shared device with the PIN window open) | Everything: the allowance rules, every booking, deciding requests, any child's goal |
| Another adult | Read every child's account and history; nothing else |
| A child | Read its own account and history, ask for a payout and take the request back, set and close its own goal |
| The wall (kiosk), and a shared device with nobody chosen | Nothing; with `pocket_money.on_wall` each child's goal as a bar, without any amount |

No write is accepted on a kiosk, whoever acts there. Accounts exist for active children
(`profile.kind = 'child'`); a child who left keeps its history, readable by adults.

## Data

All four tables are in `app`, household-scoped, with RLS enabled and forced, under the switch
(`app.module_guard`), and readable or writable by **no** device role and not by the service
role: every read and write goes through the functions below, which run as the owner. A view
could not know who is acting, and a child must never read a sibling's account.

| Table | What |
|---|---|
| `allowance_rule` | One per child: `amount_minor` (1–100 000 000), `cadence` `weekly` with `weekday` 1–7 (ISO, 1 = Monday) or `monthly` with `month_day` 1–28 or `month_last`, `starts_on`, `paused`, and `booked_through`: the last day up to which the rule is settled |
| `money_transaction` | The ledger, append-only like the points ledger. `amount_minor` signed, never 0, at most 100 000 000 either way; `reason` `opening`, `allowance`, `gift`, `payout`, `purchase` or `adjustment`; `note` (1–80 characters or none); `source_type`/`source_id`, unique per household; `booked_on`; `created_by_profile_id`; `created_at`. **No balance column anywhere**: a balance is the sum of a child's rows |
| `money_request` | A child's request: `amount_minor`, `note`, `status` `requested`, `approved`, `declined` or `withdrawn`, who decided and when, `reason` (1–120 characters, required for a decline). At most one `requested` per child |
| `savings_goal` | `title` (1–60), `price_minor`, `icon_key` (a key of the event pictures, `^[a-z0-9_]{1,40}$`), `reached_at`, `closed_at`. At most one open goal per child |

Money is whole minor units (Rappen, cents) in integers, never a float.

**Idempotency.** The ledger's unique source makes every booking happen once: an allowance is
`('allowance', '<rule id>:<day>')`, a guardian's booking `('booking', <the app's key>)`, an
opening balance `('opening', <child id>)` (hence one per child), a confirmed request's payout
`('request', <request id>)`.

**Append-only.** No device role and not the service role holds update or delete on the ledger;
a trigger refuses an update even for the owner, except the one removing a guardian causes
(`created_by_profile_id` set to null). Deleting a member deletes their account (rule,
bookings, requests, goals); deleting a household deletes all of it, with the module on or off.

## Reads

Both answer an empty result, never an error, while the module is off, so an older or
just-updated app may call them.

`api.pocket_money(p_actor)` — the accounts the caller may see, in the members' order:

```json
[{
  "profile_id": "…", "balance_minor": 3550, "currency": "CHF",
  "rule": {"id": "…", "amount_minor": 500, "cadence": "weekly", "weekday": 6, "month_day": null,
           "starts_on": "2026-12-01", "paused": false, "next_on": "2026-12-05"},
  "goal": {"id": "…", "title": "Lego-Set", "price_minor": 4500, "icon_key": "gift",
           "reached_at": null, "progress_permille": 788, "remaining_minor": 950},
  "request": {"id": "…", "amount_minor": 1200, "note": "Kiosk", "requested_at": "…"}
}]
```

`rule`, `goal` and `request` are null when there is none; `month_day` is a number, `"last"`
or null (weekly); `next_on` is null while paused. An adult gets every active child, a child
only itself. The wall, and a shared device with nobody chosen, get `[]`, or with
`pocket_money.on_wall` `[{"profile_id": "…", "goal": {"title", "icon_key",
"progress_permille"} | null}]` and nothing else.

`api.pocket_money_history(p_actor, p_profile, p_before default null, p_limit default 50)` — one
child's bookings, newest first (by `booked_on`, then `created_at`, then `id`), at most
`p_limit` (1–200):

```json
{"items": [{"id": "…", "amount_minor": -1200, "reason": "payout", "note": "Kiosk",
            "booked_on": "2026-12-03", "created_at": "…", "created_by_profile_id": "…",
            "request_id": "…"}],
 "next_before": "<id of the last item, or null after the last page>"}
```

`request_id` is set for the payout of a confirmed request. `p_before` is the previous page's
`next_before`. A child asking for a sibling's history is refused (`money_not_yours`); the wall
gets no items.

## Writes

Each starts with `app.actor(p_actor)` and `app.require_module('pocket_money')`, refuses a kiosk,
writes its audit row in the same transaction and broadcasts the topic `pocket_money` to the
household.

| Function | Who | Argument | Answer |
|---|---|---|---|
| `api.allowance_save(p_actor, p_rule)` | guardian | `{profile_id, amount_minor, cadence, weekday \| month_day (1–28 or "last"), starts_on?}` | `{id, booked, next_on}` |
| `api.allowance_pause(p_actor, p_profile, p_paused)` | guardian | | `{id, paused, booked, next_on}` |
| `api.pocket_money_book(p_actor, p_booking)` | guardian | `{key, profile_id, reason, amount_minor, note?, booked_on?}` | `{id, balance_minor, replayed}` |
| `api.pocket_money_request(p_actor, p_amount_minor, p_note?)` | the child for itself | | `{id}` |
| `api.pocket_money_withdraw(p_actor)` | the child for itself | | `{id}` |
| `api.pocket_money_decide(p_actor, p_request_id, p_approve, p_reason)` | guardian | | `{id, status, transaction_id}` |
| `api.savings_goal_save(p_actor, p_goal)` | the child for itself, a guardian for any child | `{profile_id?, title, price_minor, icon_key?}` | `{id, reached_at}` |
| `api.savings_goal_close(p_actor, p_profile?)` | the same | | `{id}` |

- **A rule** is one per child; saving again changes it. A new rule, or one whose start moves,
  starts today or later (up to a year ahead): what the child has before is its opening balance.
  Whatever is due up to today is booked at once, so a rule starting today on today's weekday
  books today.
- **Pausing** first books what is due up to today; **resuming** books nothing for the paused
  days (today's allowance, if today is a due day).
- **A booking** carries the app's key (1–80 characters, a UUID): the same key again answers the
  booking it made with `replayed: true`; the same key for a different booking is refused. The
  amount is positive; `payout` and `purchase` lower the balance; `adjustment` takes a signed
  amount and needs a note. `booked_on` is today by default, never in the future, at most a year
  back. `opening` is once per child (the same opening again answers the one there).
- **The balance** may not go below zero through a payout, a purchase, a request or its
  confirmation unless `pocket_money.allow_advance` is on. An adjustment may: it corrects a
  mistake. The child's row is locked while the balance is checked.
- **Deciding** uses the step-up of `api.reward_decide`: a guardian, with the PIN window on a
  shared device, never a kiosk. Confirming books the payout (its note is the child's) in the
  same transaction and checks the balance again; declining needs a reason the child reads.
- **A goal**: saving sets the child's open goal or changes it. The goal is reached once: the
  first booking that takes the balance to the price sets `reached_at` (at once when the balance
  is there already). Falling below and rising again does not set it again; a new price is
  checked again. Nothing is reserved: the bar is the balance against the price.

## The allowance

`app.pocket_money_book_due(p_today default null)` settles every rule of every household that has
the module on and is not deleted:

- **In the household's time zone.** "Today" is `now()` in `household.timezone`. The job runs at
  00:30 UTC, after midnight in Europe; a family west of it gets its day's allowance at the next
  run (as a catch-up, booked on its day). `p_today` overrides "today" for every household, for a
  manual catch-up and the tests.
- **Due days.** Weekly: the rule's weekday. Monthly: the day of the month, or the month's last
  day (28 or 29 February). Nothing before `starts_on`.
- **Catch-up.** Every due day after `booked_through` up to today is booked, each once: a server
  that was off for three weeks books three weekly rows on the next run, each with its own
  `booked_on`. Running twice the same day books nothing more.
- **Paused** rules book nothing, and are settled up to today as they are: their paused days are
  never caught up.
- **Off and on.** A household with the module off is skipped. Switching it on again settles
  every rule of the household up to yesterday (a trigger on the switch), so the time it was off
  is not caught up either.
- A household whose booking fails is left for the next run; the others go on. The answer is
  `{households, booked, failed}`.

The pg_cron job `wuselwall-pocket-money` (`30 0 * * *`) in `infra/jobs/schedule.sql`, beside the
other four and installed the same way (`wuselwall install`, `update` and `restore`; the hosted
deployment through the Management API), calls it as the database's owner: no Edge Function, no
secret. `api.pocket_money_nightly()` does the same for the service role; a server that runs its
jobs from the host's cron calls it with `infra/cron/pocket-money.sh` (never both).

## Notices

Through `app.notices_for`, only while the module is on and never on a kiosk:

| Kind | For | When | `name` / `profile_id` | `data` |
|---|---|---|---|---|
| `money_request` | a guardian (PIN window on a shared device) whose `notify.pocket_money_request` is on | for each open request, until dismissed | the child | `{request_id, amount_minor, currency, note}` |
| `money_decided` | the child | its latest decided request (approved or declined), decided within 14 days, until dismissed | the guardian who decided | `{request_id, status, amount_minor, currency, reason}` |

Keys are `money_request:<id>` and `money_decided:<id>`. The local notifications
(`notify.pocket_money_request` for guardians, `notify.pocket_money_booked` for the child) are the
app's, as for the other notices (Q47).

## Settings

In [21](21-household-settings.md#pocket-money): `module.pocket_money` (off, also for families
that existed before), `pocket_money.currency` (CHF, EUR, GBP, USD; EUR, or the country's default
through `app.setting_country_default`: CHF for CH and LI, GBP for GB, USD for US),
`pocket_money.allow_advance` (off), `pocket_money.on_wall` (off), and per member, self-service,
`notify.pocket_money_request` and `notify.pocket_money_booked` (on).

**The currency is fixed by the first booking.** The booking writes the effective currency as
the household's own value; from then on a trigger on `app.household_setting` refuses to change
or reset it (`money_currency_locked`), so a family that moves keeps its accounts' currency.

## Errors

| Code | Hint | When |
|---|---|---|
| WW-MONEY-001 | `money_invalid` | an amount, cadence, day, date, note, title, picture, key or cursor out of range or malformed |
| WW-MONEY-002 | `money_not_child` | the profile is no active child of the household (also another household's) |
| WW-MONEY-003 | `money_balance_insufficient` | below zero without advances |
| WW-MONEY-004 | `money_opening_exists` | a second, different opening balance |
| WW-MONEY-005 | `money_key_reused` | a booking key used for another booking |
| WW-MONEY-006 | `money_request_open` | a second open request |
| WW-MONEY-007 | `money_request_not_found` (P0002) | no such request in the household; withdrawing with none open |
| WW-MONEY-008 | `money_request_not_open` | deciding a decided or withdrawn request |
| WW-MONEY-009 | `money_reason_required` | declining without a reason |
| WW-MONEY-010 | `money_goal_not_found` (P0002) | closing with no open goal |
| WW-MONEY-011 | `money_currency_locked` | changing or resetting the currency after the first booking |
| WW-MONEY-012 | `money_not_yours` (42501) | a child for another child; an adult calling the child's functions |
| WW-MONEY-013 | `money_rule_not_found` (P0002) | pausing a child without a rule |

Besides: `module_off` (WW-MOD-001) while the module is off, `guardian_required`,
`kiosk_forbidden`, `actor_required`, `device_revoked`. SQLSTATE 22023 where not named.

## What the app still builds

From issue #346, in two more pull requests:

- `app/lib/features/pocket_money/{data,domain,ui}` with `pocket_money.dart` as its public file;
  a repository over the functions above returning `Result<T, Failure>`, the WW-MONEY codes
  mapped in `core/errors.dart`; reads through the read cache (the child sees its balance without
  network, marked stale); writes need the server, no outbox.
- Amounts entered with a number pad sheet in `core/ui` (digits and the currency's decimal
  separator) and shown with `intl`'s currency format for the household's locale.
- **Guardian side:** the settings group *Taschengeld* (each child's allowance, the currency, the
  switches), the overview of all children (from Heute's card, the member's page and Settings;
  no tab), the booking sheet (gift, purchase, payout, adjustment, opening), the decide sheet
  with the PIN, the request card on Heute and the `money_request` notice.
- **Child side:** the balance-and-goal tile on the kid home and in the simple view (larger
  numbers, the goal's picture), the account with the last bookings in plain words
  ("Taschengeld", "Ausgezahlt: Kiosk", "Von Oma"), the request sheet, the `money_decided`
  notice, the goal sheet with the picture chooser of #318, the celebration when `reached_at`
  appears (once, within the celebration budget of [26](26-colour-and-ambience.md)) with the
  offer to ask for the payout (the event `pocket_money.goal_reached`).
- **The wall:** the goal bar in the child's detail while `pocket_money.on_wall` is on.
- The local notifications for `notify.pocket_money_request` and `notify.pocket_money_booked`.
- Strings in all four languages ("Sackgeld" for de-CH, "Taschengeld" otherwise), demo data
  and `?scenario=` entries, the guide page *Taschengeld* in four languages, and the lines in
  01, 23 and 14 (Q6) that say where the line to budgeting and to points runs.
- Siri ("Wie viel Taschengeld hat Lotta?") is left for later, through the assistants module.
