# 31 — Pocket money: an account per child, held by the parents

*Added 2026-11-30 (issue #346). A module in the sense of [ADR-024](adr/ADR-024-modules.md),
switch `module.pocket_money`, off by default. Server: migration
`20261201100000_pocket_money.sql` (pgTAP 390), feature flag `pocket-money`, the fifth scheduled
job `wuselwall-pocket-money`. App: `app/lib/features/pocket_money/`, built 2026-12-01 (see
[The app](#the-app)).*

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

## The app

*Built 2026-12-01 (issue #346), in the same pull request as the server part.* Everything lives
in `app/lib/features/pocket_money/` (`data`, `domain`, `application`, `ui`, `contributions`, the
manifest `pocket_money_module.dart` and `pocket_money_routes.dart`); the rest of the app names it
only in `app/modules.dart`, the router's `Routes` and `app/app.dart` (the host below).

**When it is on.** `pocketMoneyOnProvider`: the server announces `pocket-money`, the family's
settings have loaded with the switch in them, and `module.pocket_money` is on. Its manifest
says `onWithoutSwitch: false`: unlike the modules that are older than the switches, a missing
switch counts as off once the settings have loaded, so a server older than the module has none
of its pages, rows, tiles or slots. While the settings load every module counts as on, so a link
opened at the start (a notification's) reaches its page; the module's own code waits for the
settings, so a family that has it off never sees it come and go. While it is off the
repository is `SwitchedOffPocketMoneyRepository` (every read empty, nothing asked) and the routes
are not in the router.

**Data.** `PocketMoneyRepository` over the eight functions and the two reads, `Result<T>`;
the models read the JSON above (`domain/pocket_money_models.dart`). Both reads go through the
read cache, keyed by the acting person (`pocket-money:<actor>`, the history's first page
`pocket-money-history:<actor>:<child>`), so a child sees its balance without network and the
homes' stale strip says since when. Writes need the server; a booking's key is a UUID made when
the sheet opens and sent again on a retry. The realtime topic `pocket_money` refreshes the
accounts, the history and the notices. Every `money_*` hint has its sentence in
`core/l10n/l10n.dart`.

**Money as text** (`core/money/money.dart`): `formatMoney`, `parseMoney`, `moneyInputText` and
`spokenMoney` on integers of minor units with `intl`'s currency format of the screen's language
("CHF 12.50" in Swiss German, "12,50 €" in German); a whole amount has no decimals; a negative
one carries its minus in front. A screen reader hears amounts in words ("12 Franken 50"):
`MoneyAmount` and `SpokenMoneyText` give every sentence with an amount a spoken label. Amounts
are typed on the number pad `core/ui/amount_pad.dart` (`showAmountPad`): digits, the language's
decimal separator, a key back, at most the server's cap, an optional check with its own
sentence; no keyboard.

**Parents (adult register).** `/pocket-money` (`PocketMoneyPage`): each child with balance, the
next allowance, an open request and the goal's bar. `/pocket-money/child/<id>`
(`MoneyAccountPage`): balance, the rule (set, change, pause, resume: amount, weekly on a
weekday or monthly on a day 1–28 or the last, a start not in the past), *Buchen*
(`BookingSheet`: gift "Von …", payout, purchase, correction with its note, the opening balance
until the history shows one), the open request with *Auszahlen* and *Ablehnen*, the goal, and
the history in pages. Every guardian write asks `ensureGuardian` first (the PIN on a shared
device). Another adult reads the same pages without the actions. Entry points: the
`money_request` notice on Heute (`todayNoticeSlot`; *Entscheiden* opens `DecideSheet`) and the
row *Konten der Kinder* of the group *Taschengeld* in Einstellungen (`settingsTileSlot`,
`SettingsTile.pocketMoney`). No adult tab. The settings shell has no slot for a member's page,
so the member page has no entry.

**Children.** The same account page for the child itself: what it has, the goal (set, change
and close alone, `GoalSheet` with goal pictures from the event set and the full chooser of
#318), the bookings in plain words ("Taschengeld", "Von Oma", "Ausgezahlt: Kiosk"), *Auszahlen
lassen* (`askForPayout`: the pad refuses more than the balance unless advances are allowed, an
optional note, one open request, *Zurücknehmen*). The tile `KidMoneyTile` (balance, goal bar,
"Noch CHF 9.50 bis zum Ziel"): on "Mein Tag" through `kidAfterMealSlot` (order 100, after the
meal and the wish, before the appointments: never above the chores or school); in the simple
view through `kidSimpleEndSlot` (order 100, after the shopping list, today only), larger and
with the goal's picture. The decision (`money_decided`) is `KidMoneyDecisionCard` under the
greeting (`kidUnderGreetingSlot`, order 30, after the badge and the family's moments) with
*Gesehen*; on a child's phone in the adult register it is a notice on Heute, and the balance a
block after the agenda (`todaySummarySlot`, order 20). With the module off none of these is
there and nothing else moves. A child's device asks only for its own account and history; a
sibling's page says it is not there and asks nothing.

**The celebration.** When the goal has `reached_at`, the child's own home (the tile, or the
Heute block) celebrates once (`celebrateGoalOnce`): one claim per goal on the device
(`GoalCelebrationStore`, secure storage, the newest 50 goals), the budget of specs/26
(`Celebration.claimMoment('goal-reached/<id>')`), nothing at night (the moment waits for the
morning); confetti, Wusel cheering, the badge sound, then *Auszahlen lassen* with the goal's
price or *Später*.

**The wall.** The board has no slot for content in a child's detail, so the wall itself shows
nothing. With `pocket_money.on_wall`, a child who taps its name on the wall gets the simple view,
whose tile then shows only the goal's bar and title from the wall's answer, without any amount,
and opens nothing.

**Notifications** (no push, Q47). `PocketMoneyHost` in `app/app.dart`, like the shopping trip's:
a new `money_request` (to a guardian, as the server filters by `notify.pocket_money_request`)
or `money_decided` (to the child, unless `notify.pocket_money_booked` is off) is a banner while
the app is in front and a local notification on a personal phone while it runs out of sight;
what is there at the start is not announced. The allowance is announced by the reminder plan
(`reminderPlannerSlot`, `planAllowanceDays`): on the child's own phone at 07:30 of each due day
in the plan's window, from the rule, with `notify.pocket_money_booked` on. A gift or another
booking while the app is closed is not announced.

**Settings.** The group *Taschengeld* (`SettingsGroup.pocketMoney`, `/settings/pocket-money`) is
there only while the module is on, with the row *Konten der Kinder*, `pocket_money.currency`
(its help says the first booking fixes it), `pocket_money.allow_advance` and
`pocket_money.on_wall`; the two notification switches are under Personal → Notifications. The
search finds them.

**Words.** Every string in DE/EN/FR/ES; `app_de_CH.arb` says "Sackgeld" for every German
"Taschengeld" (a test checks it), Austrian German keeps "Taschengeld". No screen of the module
mentions points.

**Demo.** `?pocketmoney=on` switches the module on in the demo (`demo/demo_pocket_money.dart`):
the daughter has a weekly allowance, saves for a Lego set and has asked for a payout; the son
has a monthly one and saves for a football. The guide page *Taschengeld* (`docs/pocket-money/`)
has its shots in `docs/tools/screenshots.mjs`.

Siri ("Wie viel Taschengeld hat Lotta?") is left for later, through the assistants module.
