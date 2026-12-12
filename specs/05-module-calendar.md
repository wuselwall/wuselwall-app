# 05 — Module: Calendar (A1)

Implements FR-1.1 – FR-1.17. Decision context: [ADR-001](adr/ADR-001-calendar-backbone.md)
and [ADR-009](adr/ADR-009-event-kinds-and-presence.md).

The school timetable and the presence model added on 2026-08-30 are specified in
[15 — School Timetable & Presence](15-module-school-timetable.md); this document covers
what the calendar itself stores, renders and publishes.

## The shape of the decision

WuselWall owns the events. Its database is the single source of truth. Everything else —
Outlook on the work laptop, the iPhone calendar, a grandparent's Google Calendar —
**subscribes** to a read-only ICS feed.

This buys simplicity at a real price, and the price should be stated plainly:

| You get | You give up |
|---|---|
| One place where an event exists. No sync conflicts, ever. | Events can only be created and edited inside WuselWall. |
| No third-party API credentials, quotas, or deprecations to track. | Outlook shows changes with a delay of **3–24 hours**. |
| No family data at Google or Microsoft. | An event created in Outlook does not appear in WuselWall. |
| A feed URL is trivially revocable and can be filtered per subscriber. | Feed URLs are bearer credentials — anyone with the link reads the calendar. |

The Outlook refresh delay is the part worth internalising now: Microsoft does not
document a fixed interval, does not let you configure one, and does not offer a manual
refresh button for subscribed internet calendars. Reports cluster around 3–4 hours and
occasionally stretch to 24. **The ICS feed is an awareness channel, not a notification
channel.** Anything time-critical is delivered by push from WuselWall itself.
*Status 2026-10-17: this is the design, not the shipped state. No push sender exists in the
repository (no `push-send` function, no push-token storage). What ships is local reminders on
personal phones, nothing sent by a server ([Q47](14-open-questions.md), [Q38](14-open-questions.md)).*

iOS Calendar is better behaved: subscribed calendars can be set to refresh as often as
every 15 minutes, and the phone is the device that actually needs to be current.

## Recurrence

Store RFC 5545 directly. Do not invent a recurrence format.

- `event.rrule` holds the rule string, e.g. `FREQ=WEEKLY;BYDAY=TU;UNTIL=20270701T000000Z`.
- `event.exdates` holds cancelled dates for simple skips.
- `event_override` holds a full modified occurrence, keyed by `recurrence_id` — the
  *original* start instant of the occurrence being overridden, exactly as ICS defines it.
- Expansion at read time, bounded to the requested window. Never materialise recurring
  occurrences into rows: the calendar has no equivalent of the task materialiser, because
  unlike tasks, occurrences carry no state.
- The walk is the server's own (`supabase/functions/_shared/occurrences.ts`, since 2026-11-02,
  security review F6): a rule without `COUNT` starts at the first period that reaches the
  window, every walk ends with the window, and no walk examines more than 100,000 periods.
  The `rrule` library, which stepped a rule that never matches day by day to the year 9999,
  is kept as the reference the differential test compares the walk against. The subset is
  checked the same way in the Edge Functions and in SQL (`app.rrule_valid`, triggers on
  `app.event` and `app.task_definition`): `INTERVAL` at most 999, `COUNT` at most 9999, no
  rule that can never match (a `BYMONTHDAY` none of its months has, `BYDAY` mixing plain and
  n-th weekdays, a `BYSETPOS` beyond what a period holds), no series before 1900, no `UNTIL`
  before the start.

**Timezone rule:** a weekly 07:00 event is stored with the household's zone (e.g.
`timezone = 'Europe/Berlin'`) and expanded in that zone, so it stays at 07:00 across the DST boundary. Storing only a UTC
instant and expanding in UTC shifts it by an hour every March and October. This is the
single bug most likely to make the family distrust the calendar.

**All-day rule:** stored as `DATE`, emitted as `VALUE=DATE` with a `DTEND` of the day
*after* the last day (ICS end dates are exclusive). Getting this wrong shows a birthday
on the wrong day in Outlook, which is exactly the kind of error that discredits the
whole system.

## What a calendar entry can be

Three things reach a calendar surface, and they behave differently on purpose:

| | Stored as | Rendered as | In the agenda? | Editable there? |
|---|---|---|---|---|
| **Appointment** | `event`, `kind='appointment'` | A block at its time, or an all-day chip | Yes | Yes |
| **Presence** | `event`, `kind='presence'` | A band across the day, behind everything else | No | Yes |
| **Lesson** | Projected from a `timetable` | A compact school-day span, or a grid cell | Only as the day's span | No — timetable actions only |

Keeping presence in the `event` table means recurrence, overrides, attendees, audit and
ICS emission are written once. Keeping lessons *out* of it means sixty weekly series never
have to be maintained by hand. Both decisions are argued in
[ADR-008](adr/ADR-008-school-timetable-model.md) and
[ADR-009](adr/ADR-009-event-kinds-and-presence.md).

A new event starts on a page of templates (built-in, saved by the family, or suggested from
its own history) that fill in the editor; what is saved is an ordinary event
([28](28-event-templates.md)).

**A tap on a free time** (*added 2026-11-29, issue #335, FR-1.23*). In the day, three-day and
week grids a tap or click on the free room of a day's column marks the half hour the tap
fell in with a box that shows a plus (09:40 gives 09:30; the room under the last hour line
counts as 21:30). A second tap, on the box, is **Neuer Termin** for that day and time: the
same page of templates opens, and the editor starts at that half hour and lasts an hour.
Two taps on purpose: on a touch screen a tap that was meant to start a scroll then only
places a mark, and a tap on another free time moves it. The mark goes when other days come
into view. A chosen template starts at the marked time too and keeps its own length; an
all-day template stays all-day. An appointment keeps its own tap, and a drag still scrolls
or swipes. The free room itself is not a control for a screen reader or the keyboard (the
appointments inside it would be controls within a control); the mark is a button named
"Neuer Termin, 09:30", and the **Neuer Termin** button stays the way without a pointer. The
pinned area and the month view do not take the tap. App only: the time travels in
`EventEditArgs.startMinute`, no server change.

**A tap on the date heading** (issue #366). In the day, three-day and week grids,
a tap or click on a date heading opens the editor with an all-day appointment for that
date. Press and hold the date heading for *Termine bis* (FR-1.19).

**Proposals while typing** (*added 2026-11-14, issue #239*). While somebody types the title or
the place of an event, a short list under the field proposes what the family entered
before; a tap, or the arrow keys and Enter, takes one over. Enter alone (the keyboard's
Done) keeps what was typed, so a new title that begins like an old one is never replaced by
it. Up to five proposals: the
entries that start with what is typed come first, then the ones with a word that does
(case, umlauts and accents do not matter), each group by how often the family used it, then
how recently, then alphabetically. An entry equal to the typed text is not proposed. A picked
title also fills the place and the picture the family usually gave that title, but only
where the form has none yet; date, time and people stay as they are. The history is read
by the app from `api.events` (the last 500 appointments by change date) and grouped in the
app, so it needs no server change and works with every server; against a server without
the lighter day the picture is not read. The chore title of the tasks module
([06](06-module-tasks.md)) works the same way.

### Flexible by construction

The requirement that arrived with A5 — *appointments should be flexible: regular for when
Sarah is working, ad hoc for when David is travelling* — is met by three small things
rather than a new subsystem:

1. **`rdates`.** A series can be an explicit list of dates, not only a rule. The rota that
   arrives as a PDF each month is one series with fourteen `RDATE`s, entered by tapping
   days in a month grid.
2. **`status='tentative'`.** A trip that might happen is worth showing, dashed and at 60%
   opacity, and it travels into Outlook as `STATUS:TENTATIVE`.
3. **`event_override`.** Already there for recurrence; it is also what makes a swapped
   shift a two-tap change instead of a re-entry.

### Occurrence sources

`getOccurrences(window, filter)` is the single read path behind every view and the ICS
feed. It composes sources rather than querying one table:

```
events      → expand rrule + rdates − exdates, apply overrides      (editable)
school      → project timetables − holidays ± exceptions            (read-only)
imported    → app.external_occurrence, subscribed ICS, built 2026-10-14 (read-only)
tasks       → due task instances, when the caller asks for them     (read-only)
```

Every source returns the same `Occurrence` shape: id, source, uid, title, start, end,
all-day flag, kind, member ids, colour, importance, editability. The views never learn
where an occurrence came from beyond that flag, which is why adding imported feeds later
is a source implementation rather than a UI change.

## Views

| View | Register | What it is for |
|---|---|---|
| Day / 3-day | adult | The detail, on a phone |
| Week | adult | Planning. Presence bands behind, appointments in front |
| **Week board** | kiosk | The kitchen's standard screen — [09](09-clients-and-ux.md#the-week-board) |
| Stundenplan grid | adult, kid | The timetable as a grid — [15](15-module-school-timetable.md#views) |
| Month | adult | A read-only overview for planning across weeks (built 2026-10-24, below); the rota editor's date grid |

**The month view** (built 2026-10-24, formerly [23](23-roadmap-after-alpha.md) R1.6) is the fourth
view in the adult calendar's switcher. Six weeks from the Monday on or before the first, ISO
week numbers on the left, today framed. It only reads: each day names its public holiday, its
birthdays with a cake ("Paul wird 8", 29 February on 1 March as `ageOn` has it) and its key
appointments and traditions (title and icon), and only counts every other appointment as
"+n" (also what does not fit at large text). Presence is left out. Ferien (`school_holiday`
rows of kind `holiday`, back-to-back ones one stretch) run as a soft band across their days.
Tapping a day opens the day view, where editing stays. Birthdays show whatever
`ambience.birthdays` says: the month is information, the ambience switch only decoration. The
public holidays come from the `occurrences` function when asked with `holidays: true`, by the
week board's rule (the family's household-wide row first, else the region's, in the
household's language); from an older server, only the family's own rows show. The kid
register has no calendar and the wall its week board, so neither has the month.

**Narrow columns never cut a word.** Below 60 px a column shows marks instead of text: in
the month a day's lines become its holiday flag, cakes, appointment pictures or colour dots
(the "+n" counts the rest); in the week an all-day chip shows its picture or first letter,
a timed block its picture or its first attendee's initial, a presence band its colour. The
tooltip and the screen reader keep the words. The day view names its day in full once, as
the heading; the app bar says it short ("Mo 26.10."). Every grid leaves the floating
buttons' height free at its end, so no hour or day stays under them. A phone (under 600 px)
floats only **Neuer Termin**; a new tradition starts from its tile on that page. A narrow
presence band shows its title's first letter, and every narrow tile's tooltip names the
title, the time and who.

### Back to today

*Added 2026-12-12, issue #391, FR-1.25.* The view and the day in view survive a trip to another
tab, so that someone planning can look something up and come back. Hours later that turns
against the family: a day three weeks ahead, opened the next morning, is taken for today. So
the day in view is kept only while the calendar is in use. When it comes on screen (its tab
is opened, the app returns from the background) more than 30 minutes after it was last shown
or touched, it shows today; on screen and untouched for 30 minutes, it goes back to today as
well. The view (day, three days, week, month) stays. Every touch on the grid and every step in
the toolbar counts as use, and so does a day opened from elsewhere (the search, a day of the
month). A page above the calendar (the editor) is somebody at work: the day stays under it.
The rule lives on the device (`CalendarViewNotifier.shown` and `rested`,
`calendarRestsAfter`); it is no setting. A child's four days and the wall's week board always
start at today and are not concerned.

The week board is a *composition* of this module, `school` and `meals`, and it is the
screen the household will look at most. Treat its query — seven days, key appointments,
presence, projected school days, meals with attendees — as a first-class read model with
its own test, not as four independent fetches the client stitches together.

## The ICS feed

### URL and authentication

```
GET https://api.example.org/ics/{token}.ics
```

- `token` is 32 random bytes, base64url-encoded. Only its hash is stored.
- One token per subscriber, with a human label ("Work laptop Outlook", "Oma").
- Each token carries a `filter`: which member's events, which calendars, which **kinds**,
  and how much school to include (`off` | `day` | `lessons`). The work-laptop token can
  exclude the children's chore-derived entries so the Outlook view stays professional.
- **New tokens default to appointments only**: presence off, school off. A child's daily
  whereabouts and an adult's shift pattern are the two things in this system most worth
  not sharing by accident. Turning them on is one checkbox and a deliberate act.
- A settings page lists tokens with `last_fetched_at` and a fetch count, and lets any
  one be revoked without disturbing the others.
- The endpoint is rate-limited, returns nothing but calendar data, and is excluded from
  every log that records full URLs. Treat the token as a password in a query string,
  because that is what it is.

### Response behaviour

- `Content-Type: text/calendar; charset=utf-8`
- `ETag` derived from the household's highest event revision plus the filter hash;
  honour `If-None-Match` and return `304`. Outlook polls whether or not anything
  changed; the 304 path should cost almost nothing.
- `Cache-Control: private, max-age=900`
- Emit `X-WR-CALNAME` and `X-WR-TIMEZONE` — Outlook and Apple both use them for the
  calendar's display name.
- Window the output: from 90 days in the past to 400 days ahead, plus all recurring
  series regardless of window. An unbounded feed grows until clients start truncating it.

### Correctness checklist for the generated file

These are the things that silently break subscribers:

- `UID` stable and globally unique per event — never regenerated on edit.
- `SEQUENCE` incremented on every modification.
- `DTSTAMP` present on every `VEVENT`.
- Lines folded at 75 octets; `,` `;` `\` and newlines escaped in text fields.
- `VTIMEZONE` components emitted for every timezone referenced.
- CRLF line endings. Yes, really.
- Cancelled occurrences as `EXDATE`, modified ones as a second `VEVENT` with
  `RECURRENCE-ID`.
- `RDATE` emitted alongside `RRULE` where a series uses both, so a rota reaches Outlook as
  one series rather than fourteen events.
- `STATUS` emitted for tentative and cancelled entries. A cancelled event must keep being
  emitted with `STATUS:CANCELLED` for a while — dropping it silently leaves it on the
  subscriber's calendar forever.
- Presence entries carry `TRANSP:TRANSPARENT` and a `X-WUSELWALL-KIND:presence` marker, so
  a subscriber's free/busy is not blocked by "Julia arbeitet".
- Projected school days use deterministic UIDs (`schoolday-{profileId}-{date}@domain`) and
  a `SEQUENCE` derived from the timetable's `updated_at`. Random UIDs here mean a fresh
  set of ghosts in Outlook every time the feed is rendered.

Validate the output against a reference implementation in CI, and test against real
Outlook and real iOS at least once before declaring the module done. ICS is a format
where "it parses" and "it renders correctly in Outlook" are different claims.

## Subscribing — the actual steps

Worth writing into the household documentation, because these are done once and
forgotten:

**Outlook (work laptop, Microsoft 365 web or new Outlook):** Calendar → Add calendar →
Subscribe from web → paste the `https://…/ics/{token}.ics` URL → name it "Family" →
choose a colour. Note: the classic Outlook desktop client's *Internet Calendars* tab
also works and sometimes refreshes more eagerly, but the account-level web subscription
follows you across devices.

**iPhone / iPad:** Settings → Apps → Calendar → Accounts → Add Account → Other → Add
Subscribed Calendar → paste the URL. Then set the fetch interval under Fetch New Data.
Alternatively, tapping a `webcal://` link opens the same dialog directly — worth
generating that link form in the UI.

## Later: two-way for the phones

If read-only proves too limiting on the phones (creating an event has to happen in
WuselWall, which is fine at a desk and annoying on the move), the upgrade path is a
**CalDAV endpoint**, not a Google integration. Either implement CalDAV on top of the
existing event tables, or run Radicale alongside and treat one Radicale collection as a
writable inbox that WuselWall polls. Both are Phase 3 or later. Outlook is not part of
this path — it has no meaningful CalDAV support, which is precisely why the ICS feed
exists.

## External calendars (subscribed ICS, FR-1.9)

Sports fixtures, rubbish collection and school events are published as ICS. Built 2026-10-14
ahead of M2, with a design change from the first draft: the
imported occurrences are not `calendar` rows with `kind = 'imported'`. They live in their own
tables, `app.external_calendar` (the subscription: name, address, colour, members, the flag for
the kitchen display, active, last attempt and last error) and `app.external_occurrence` (plain
rows, one per occurrence in a window of 30 days back and 400 days ahead). The reason: the
family's own events stay the only rows that can be edited, and a feed rewritten every hour
cannot touch them. The read path composes them as the `imported` source above, read-only, in
the calendar's colour with an RSS mark.

- **Who fetches:** the server only. `calendar-import` runs hourly from `infra/cron/calendar-import.sh`
  (at most 20 feeds per run, each one whose last attempt is older than 55 minutes), and a guardian's
  "Jetzt aktualisieren" fetches one feed at once. The apps never contact the address. The attempt
  is recorded before the fetch (`api.external_calendar_begin`, `last_attempt_at`, migration
  `20261102130000`): a worker the runtime stops leaves a trace, the next attempt counts it as a
  failure (`last_error` `interrupted`), and a feed that fails three times in a row waits six
  hours, six times a day (`consecutive_failures`), so one broken feed never holds the others
  back. The guardian's button waits five minutes after the last attempt, not the last result.
- **A stranger's feed:** `ical_parse.ts` caps VEVENTs per feed (5000), overrides per series
  (400), RDATEs (366) and EXDATEs (1000) per event, counts what it dropped (`capped`), and
  drops a rule that can never match or a series that starts before 1900 like an unsupported
  one (first occurrence kept, counted in `unsupported`). The functions container gives a
  person's request two minutes and 10 s of CPU (30 s hard); the jobs keep the generous limits
  (`infra/supabase/volumes/functions/main/index.ts`).
- **Who manages:** guardians, on a personal device or with a current step-up on a shared one;
  Einstellungen → Kalender von außen hinzufügen. Add, edit, delete, pause, "Jetzt aktualisieren". A kiosk
  cannot. Members see the imported occurrences. The address is a secret when it carries a token,
  so it is split: `api.external_calendars` (readable by every live device of the household) shows
  only `url_host`, the host name for display; the full address comes from `api.external_calendar_url`,
  which answers guardians on a personal device or with a current step-up, and nobody else (a child's
  device, the kiosk, a revoked device and other households are refused). The edit form loads it that way
  and sends the address only when it was changed.
- **Parsing:** the feed is expanded on the server (`_shared/ical_parse.ts`): recurrence, all-day
  entries, and the feed's own time zone. Changing the address deletes the calendar's occurrences
  and fetches at once.
- **Safety:** the fetch rules are in [11](11-security-and-privacy.md#outbound-calendar-subscriptions):
  https only, public addresses only, every redirect checked, 15 seconds, 2 MB. Each import
  reads the full bounded feed and re-expands the rolling 30-day past / 400-day future window
  in the current household timezone (2026-10-25). A source ETag alone cannot validate these
  derived rows: even unchanged source bytes need a new expansion as days or the zone change.
  The import therefore sends no `If-None-Match` (a 304 is recorded as `http_304`; the stored
  ETag is bookkeeping only). Instead the database compares a hash of the canonical expanded rows
  with the last stored one (`app.external_calendar.rows_hash`, migration `20261025160000`): an
  identical result only updates `last_fetched_at` and clears `last_error`; a changed one replaces
  the rows and broadcasts `calendar`, so the hourly import does not make every device refetch.
  The shared fetch helper still supports conditional requests for callers retaining source bytes.
- **Outbound (built in code 2026-10-15):** a feed token whose filter has `subscribed` true
  carries the household's active imported occurrences under the `external` key
  (`supabase/migrations/20261015101000_feed_subscribed.sql`, `api.ics_feed`). The renderer
  (`supabase/functions/_shared/ics.ts`) writes them as plain VEVENTs, and the feed's ETag covers
  them (`supabase/functions/ics/index.ts`). Off by default for every token. Not verified in a real
  Outlook or iOS subscription: that check is in the [release checklist](release-checklist.md).

## A reminder for one event

*Built 2026-11-14 (issue #256), FR-1.22.* Until now a phone knew one lead time for every
appointment (`notify.event_reminder`, 5 to 120 minutes, per person). "The day before the dentist"
could not be said. An appointment can now carry its own reminder.

- **It belongs to the event**, not to the person who set it: `app.event.reminder_minutes`, one
  value, null for none (migration `20261114120000_event_reminder.sql`, pgTAP 310). Everyone the
  event concerns (its attendees, or the whole family when it has none) gets it, each on their own
  phone. A parent sets "the day before" on a child's dentist appointment, and the child's phone
  and the parent's both say so. Decided with the owner: one reminder per event, for everyone
  concerned, over a reminder per person or one kept on a single phone.
- **Still a local notification** ([Q47](14-open-questions.md)): the server stores the number and
  sends nothing. The phone plans it with its other reminders
  (`app/lib/features/reminders/domain/reminder_plan.dart`), so it comes only on a personal phone
  with reminders switched on, and a phone whose app has not been opened since the reminder was
  set does not know of it.
- **What the editor offers:** none, 15 and 30 minutes, 1 and 2 hours, 1 day, 2 days, 1 week
  (`event_reminder.dart`). The server takes any whole number of minutes from 0 to 40320 (four
  weeks), so a later app can offer more without a migration; a stored value the list lacks is
  shown as one more choice, never changed by opening the event. The phone plans the appointments
  of two weeks, so a lead time over one week would be missed: offer none without widening
  `reminderWindowDays`.
- **An all-day event** has no clock time to count back from. It takes whole days only (the server
  refuses anything else) and reminds at 09:00, that many days before.
- **It replaces the personal lead time** for that event: an event with its own reminder notifies
  once, at its own time, also for a person whose `notify.event_reminder` is off. An event without
  one follows the person's setting as before.
- **Whole days are counted on the calendar**: a day before 09:00 is 09:00 the day before, also
  across a summer-time change. Only the rest of a lead time is counted in minutes.
- **The text** says how far ahead it is: "Beginnt um 08:30" on the day itself, "Morgen um 08:30",
  "In 2 Tagen um 08:30", for an all-day event "Morgen, ganztägig".
- **A series** has one reminder for all of its dates; an override of one date (`event_override`)
  carries none of its own. **A presence entry** has none: the server refuses one and clears a
  stored one when an event becomes a presence entry.
- **Older apps and servers:** `api.event_save` keeps the stored value when the key is missing, so
  the previous app release edits an event without losing its reminder; where that edit turns the
  event into an all-day one, a value that is not whole days is cleared. A file received again
  ([Receiving one](#receiving-one)) leaves the key out too and keeps the copy's reminder. The
  server announces the feature `event-reminder`; on a server without it the editor does not show
  the choice. `api_version` stays 1.

**Not built:** several reminders on one event, a reminder per person on a shared event, a
`VALARM` in the outbound feed (a subscribed calendar would remind a second time beside the app),
and a reminder in saved templates.

## Finding an appointment

*Built 2026-11-28 (issue #299), FR-10.2.* The views show a window: a week, a month. "When is
the dentist?" and "when were we last at the vet?" ask about no particular window, so the answer
cannot come from what the app holds (at most 62 days of occurrences). The server answers.

- **A function, no table.** `search` (Edge Function, `_shared/search.ts`) takes `{query,
  limit?}` and answers `{today, timezone, upcoming, past, more}`, the occurrences in the
  shape `occurrences` uses. It acts as the caller, so RLS decides what is read: the caller's
  `api.events`, `api.event_overrides` and `api.external_occurrences`. Matching and expansion
  run in the function, like every expansion (never in SQL or the app). Nothing is indexed,
  nothing about a query is stored or logged. A family's calendar is small enough to read
  whole (ten pages of a thousand rows per view at most); an index in the database is the
  next step should a family outgrow that, and would change nothing for the app.
- **What matches.** The query's words, folded like the shopping search (case, umlauts,
  accents); every word has to be found in the title, the place or the note. 2 to 80
  characters (`query_invalid` otherwise).
- **What comes back.** One answer per event.
  - A one-off event is found at any date.
  - A series is one answer: its next date that matches, or its last when none is to come,
    400 days either way (more than a year, so a birthday always has its next one). A date of
    a series that was renamed or moved elsewhere is matched by what it says itself: "Turnier"
    finds the one training that became a tournament, and "Training" skips that date.
    Cancelled events and cancelled dates are never found.
  - A subscribed calendar's appointment is one answer per source event by the same rule,
    within what the import keeps (30 days back, 400 ahead).
  - `upcoming` (running or to come) is sorted soonest first, `past` latest first; in both, an
    answer with every word in its title comes before one that matched in the place or note.
    30 per side unless `limit` says otherwise (100 at most); `more` says that a side was cut.
- **In the app** ([09](09-clients-and-ux.md#search)): *Termine suchen* opens from the
  calendar's toolbar, as a button after the views where the bar shows them side by side and
  as the last entry of the view menu elsewhere (a phone's bar has no room for one more
  button). The page asks 350 ms after the last keystroke. A result shows the title, the date
  with its year, the time and the place; a series has the repeat icon. A tap opens that day
  in the calendar's day view, where the appointment stands among the day's others and opens
  as it always does (the editor, the imported appointment's sheet, the trip). An appointment
  still running is shown on today.
- **Older servers and no network.** The functions announce the feature `search` themselves
  (`runtimeFeatures`; it needs no migration). Without it the calendar's entry opens the search
  over everything else and no request is made. Search answers are not kept in the read cache:
  without the server there is a failure row with *Erneut versuchen*, and what the app holds
  itself is still searched.
- **The demo** answers from its in-memory calendar by the same rule (`DemoCalendarRepository.search`).

## Sharing one event

*Added 2026-11-11 ([Q60](14-open-questions.md)), FR-1.20.* A family arranges a Spieleabend with
another family and wants to send them the date. The other family may use WuselWall on a server
of its own, or Outlook, or the phone's calendar. Nothing may pass *between* households
([01](01-vision-and-scope.md#explicitly-out-of-scope)), and WuselWall is not a messenger (P8,
[23](23-roadmap-after-alpha.md)).

So the app writes **one calendar file and hands it to the device's share sheet**. The family's
own messenger or mail program carries it; the recipients open it in whatever calendar they use.

- **The server takes no part.** The file is built on the device
  (`app/lib/features/calendar/domain/event_ics.dart`) from the event the editor already loaded.
  No address of the other family is stored, no mail is sent, no link is created and nothing is
  logged, because nothing reaches the server.
- **What the file holds:** title, start and end, place, the repeat rule with its cancelled
  dates, the status (tentative or confirmed), and the notes **only when switched on** in the
  sheet. Never the attendees, the household's name, presence, pictures, Vorfreude or tradition
  flags. The UID is the event's own (`<event id>@wuselwall.app`), so sending the event again
  after a change lets a calendar app replace its copy; `SEQUENCE` is the event's.
- **No reply channel.** `METHOD:PUBLISH`, no `ORGANIZER`, no `ATTENDEE`: no calendar app offers
  to accept or decline, and nothing comes back to WuselWall. Answers happen where the file was
  sent.
- **The sheet shows what leaves** before anything is sent: the title, the time in the event's
  zone and the place, and the notes once they are switched on.
- **A reminder for the recipients** is optional (none, one hour before, the day before): a
  `VALARM` their own calendar app shows. WuselWall notifies nobody outside the household. For
  an all-day event the day before means 09:00.
- **A series:** opened on one date, the sheet sends only that date by default (its own UID,
  no rule) or the whole series. Dates moved one by one live in `event_override`, which the
  editor does not load, so a shared series carries them at their usual time; the sheet says so.
- **Times** follow the feed's rules: local time with `TZID` and a `VTIMEZONE` built from the
  zone's real transitions (the bundled `timezone` database), UTC only when the zone is unknown.
- **Who:** a guardian on a personal device, and only for appointments. Presence entries,
  imported occurrences, kid devices and the wall offer no sharing.

**Not built, on purpose:** a link that follows later changes (it would need a public token per
event on the family's server), invitations mailed by the server, a list of befriended families,
replies and comments. Each one is a step towards a messaging service.

### Receiving one

*Built 2026-11-12, FR-1.21.* The other side: a family that uses WuselWall opens such a file, or
any calendar file with one event (an Outlook or Google export, a club's invitation).

- **Ways in:** "Open with WuselWall" on the file (Android: an intent filter for `text/calendar`;
  iOS: the document type `com.apple.ical.ics`), or Neuer Termin → **Aus einer Datei**, which is
  also the way on the web. An opened file arrives through `app_links` like a link (`content://…`
  or `file://…`); the bootstrap hands it to `FileHost`, which waits until the device is in its
  family. Android reads the content address in `MainActivity` (channel `wuselwall/files`),
  because only the activity that was given the file may read it.
- **Nothing is saved before a guardian says so.** The import page shows title, time, place and
  notes, lets the guardian choose who takes part (nobody: the whole family), and only then
  writes. A guardian on a personal device only; a child's device, a shared device and the wall
  are told so. A page that refuses (such a device, or a file that is no event, holds several,
  is too large or is cancelled) says why and offers one button, *Schließen*, so that a family
  does not depend on the bar's arrow alone.
- **The event becomes the family's own:** a normal row with its own id and uid, editable and
  deletable like any other, in the outbound feed like any other. There is no link back to the
  sender and nothing is sent to them.
- **The same event again:** the server keeps the file's UID and SEQUENCE on the row
  (`app.event.source_uid`, `source_sequence`, migration `20261112100000`; never in `api.events`
  or the feed). `api.event_import_lookup` finds the copy, and the page then offers
  *Termin aktualisieren*: title, time, place and notes are replaced, the family's choice of
  people stays. A file the family sent itself is recognised by the row's own uid and only
  opens that event. `api.event_import` is `api.event_save` plus the origin in one transaction;
  both functions are for guardians and never for a kiosk. A server before this migration
  (no `event-import` feature) adds the event with `api.event_save` and cannot recognise a second
  copy.
- **What is read** (`app/lib/features/calendar/domain/ics_import.dart`): one event per file;
  several VEVENTs are accepted only when they share one UID (a series with its moved dates;
  the series is taken, the moved dates are not). SUMMARY, DTSTART, DTEND or DURATION, LOCATION,
  DESCRIPTION, RRULE, RDATE, EXDATE, STATUS, UID and SEQUENCE; everything else is dropped:
  alarms, organiser, attendees, attachments, links. A cancelled event is refused.
- **Times:** UTC as written; a `TZID` the bundled database knows (and the Windows names Outlook
  writes) in that zone; a time without a zone, or with a zone nobody knows, in the family's
  zone. An event without an end lasts an hour (a day for an all-day one).
- **Repeat rules** are checked on the device with the server's own pattern (`app.rrule_valid`).
  A rule the calendar cannot store is dropped and the page says that only the first date is
  added.
- **A stranger's file:** the rules are in
  [11](11-security-and-privacy.md#a-calendar-file-from-outside).

**Not built:** following later changes by itself (the sender shares again), and an answer to the
sender.

## v1 scope cut

**In:** create/edit/delete, all-day and timed, attendees, recurrence with overrides,
`rdates` rotas, presence entries with six states, tentative status, the key-appointment
flag, day/3-day/week views, the composed week board for the wall display, outbound feeds
with per-token filtering by member, calendar and kind, and revocation.

**Out:** imported feeds, CalDAV, invitations to people outside the household, attachments,
reminders that are not push notifications, free/busy queries and conflict detection,
natural-language event entry.

*Historical cut, as written in August. Since then built: imported feeds (above, including
their outbound feed), local reminders (Q47, and [one of its own for an event](#a-reminder-for-one-event)) and one event as a file for another family
([Sharing one event](#sharing-one-event), no invitation: no reply comes back). Still out: CalDAV, invitations to outsiders,
attachments, free/busy, conflict detection, natural-language entry.*
