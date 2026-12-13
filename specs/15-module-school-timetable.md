# 15 — Module: School Timetable & Presence (A5)

*Added 2026-08-30, after the original four modules were specified. Implements
FR-7.1 – FR-7.13, FR-7.15, FR-7.16 and the presence half of FR-1.11 – FR-1.17. Decision context:
[ADR-008](adr/ADR-008-school-timetable-model.md) and
[ADR-009](adr/ADR-009-event-kinds-and-presence.md).*

Read [05 — Calendar](05-module-calendar.md) first. This module does not replace it: the
Stundenplan is a *pattern* that the calendar renders, and presence is an *event kind* the
calendar already stores. Both exist because the same question — "what does this week look
like?" — has three different answers depending on who is asking:

| Question | Asked by | Answered by |
|---|---|---|
| "Does she need her sports kit tomorrow?" | A parent, at 21:00 | The **Stundenplan** |
| "Are you working on Thursday?" | The other parent, planning | A **presence** entry, maintained as a pattern |
| "When are you back?" | Everyone, constantly | A **presence** entry, entered ad hoc |
| "What is on this week?" | The kitchen, at a glance | The **week board** ([09](09-clients-and-ux.md)) |

---

## Part 1 — the Stundenplan

### Why it is not just recurring events

The obvious implementation is one recurring event per lesson: `FREQ=WEEKLY;BYDAY=TU`
until the end of the school year, one series per subject per slot. Two children, six
lessons a day, five days a week is roughly **sixty recurring series**, and every one of
them needs an `EXDATE` for every single day of every school holiday. Germany gives you
around 75 of those per year. That is 4,500 exclusion dates to maintain by hand, and every
"beweglicher Ferientag" announced by the school in November means editing sixty series.

It also gets the editing model wrong. Nobody edits a timetable one lesson at a time. It
arrives as a grid on a sheet of paper in the first week of term, it is typed in once, and
thereafter it changes in whole rows ("Mittwoch ist jetzt Schwimmen") or on single dates
("Deutsch fällt heute aus").

So the timetable is stored as what it is — a **pattern**: weekday × period → subject,
valid for a term, minus the holidays, plus the exceptions. It is projected into the
calendar at read time. See [ADR-008](adr/ADR-008-school-timetable-model.md) for the
alternatives and what this costs.

### The pieces

```
school            the school itself: name, Bundesland (drives the holiday feed)
school_period     the bell times: 1. Stunde 08:00–08:45, Pause, 2. Stunde 08:50–09:35 …
school_term       Schuljahr / Halbjahr, with a start and end date
subject           Mathematik, short "Ma", a colour and an icon
timetable         one child + one term + one class → the grid
timetable_lesson  one cell of that grid: weekday, period, subject, teacher, room
timetable_exception  one date: Entfall, Vertretung, Raumänderung, Zusatzstunde
school_holiday    Ferien, bewegliche Ferientage, closures — suppress the whole day
```

Columns are in [04 — Data Model](04-data-model.md#school-stundenplan).

**Bell times are shared, not repeated per lesson.** A lesson stores a period index, not a
clock time. When the school moves first period from 08:00 to 07:55 — which happens — you
change one row and every child's timetable at that school moves with it.

**Named slots** (*built 2026-12-12, issue #388*). A day has parts that are no lesson: the
*Ankunft* before the first lesson, the *Verabschiedung* after the last, the *Mittagstisch*, the
*Auffangzeit* of a kindergarten. A school keeps them as a `school_period` of kind `lesson` that
has a `label` ("Ankunft"); a period without a label is a counted lesson. No migration and no
new column: `api_version` stays as it is, and the server's index bounds (1–15, unique per
kind) are unchanged. A child's timetable has a cell in it as in any lesson row: a
`timetable_lesson` of kind `lesson` with a `title` and **no subject**, one per weekday the slot
applies to ("Ankunft" on Monday to Friday, "Verabschiedung" only on Wednesday). In the
editor's grid such a cell is a switch, one tap per weekday (a long tap still opens the subject
dialog); the cell's title follows the slot's name when it is renamed.

**Numbering.** Real lessons are numbered **1..n by start time**, so the number a family reads
("3. Stunde") is the stored index. Named slots take the indexes **from 15 downward**, in time
order, and keep the index they already have while it is free (found by the same label, else
by the same start). A break takes the number of the real lesson before it, or the next free
one (the first break of the day that comes before any lesson takes 1). One school therefore
has at most 15 lessons and named slots together and 15 breaks. A named slot is never counted:
the wall's detail, the week grid, the ICS feed's lesson summary and Siri say its name, not "15.", and the
packing list is not affected (a cell without a subject carries no equipment). An app of
before 2026-12-12 knows none of this and shows such a slot as "15." with the cell's title: it
is harmless, and never wrong about the time.

**Order.** The order on screen is **always by start time** (then end, a lesson before a break,
then the index), in the bell-time list, the timetable editor, the week grid, the wall's
detail and the preview. The index is only an identity that lessons and dated exceptions
point at.

**A/B weeks.** Many German schools alternate a Doppelwoche. `timetable.week_cycle` is
`'weekly'` or `'ab'`, and each lesson carries `week_parity` of `all`, `a` or `b`. The
parity of a given calendar week is derived from `school_term.ab_anchor_week` — an anchor
plus ISO week arithmetic, never a stored per-week table. If the school does not use A/B
weeks, `week_cycle='weekly'` and the whole concept is invisible in the UI.

**Hort, Betreuung and AGs are lessons too.** `timetable_lesson.kind` is
`lesson | care | club`. "Hort bis 15:30" is a care row on four weekdays, and it is
exactly what a parent needs to see on the week board. Modelling it separately as presence
would split one child's day across two mechanisms for no benefit.

### Projection: from pattern to occurrences

A single pure function, tested to death, because everything downstream depends on it:

```ts
projectSchoolDays(
  timetables: Timetable[],        // valid on the dates in the window
  window: DateRange,
): SchoolOccurrence[]
```

The rules, in order — order matters and the tests should enforce it:

1. For each date in the window, take the timetables valid on that date (`valid_from` /
   `valid_to`, and the term's range).
2. Drop the date entirely if a `school_holiday` covers it for that school. Weekends too,
   unless a lesson exists for that weekday.
3. Expand the lessons for that weekday, filtered by the week's A/B parity.
4. Resolve times from `school_period` (or the lesson's own override, for the rare lesson
   that does not sit on the grid).
5. Apply `timetable_exception` rows for that date: `cancelled` removes, `substituted`
   and `room_change` rewrite, `extra` adds — and an `extra` may land on a holiday, which
   is how a Wandertag or a Nachschreibtermin gets in.
6. Emit occurrences that are **read-only in every calendar surface**. There is no path
   from a rendered lesson to an editable event, because there is no event.

**Stable identity.** A projected occurrence still needs a stable id, because it goes into
the ICS feed and Outlook will show ghosts if ids move. Derive it deterministically and
never randomly:

```
lesson-{lessonId}-{YYYYMMDD}@<domain>          one lesson, if lessons are emitted
schoolday-{profileId}-{YYYYMMDD}@<domain>      the collapsed school-day block
```

A `SEQUENCE` for these is derived from the timetable's `updated_at`, so an edited grid
propagates as a modification rather than a delete-plus-create.

### What goes into the ICS feed

**Not sixty lessons a week.** An Outlook calendar containing "Mathematik", "Deutsch",
"Sport" six times a day for two children is unusable, and it is precisely the sort of
noise that makes someone unsubscribe the family calendar from their work laptop.

Default: **one collapsed all-day-adjacent block per child per school day** —
`Mia: Schule 08:00–13:00`, with the day's subjects in the description, and any Entfall or
Vertretung noted there too. Per feed token, this is configurable to `off` (nothing) or
`lessons` (everything), because a grandparent's feed wants neither and a tablet in the
hallway might want all of it.

The default for a *new* token is `off` for school and presence. Sharing a child's daily
whereabouts should be a deliberate act, not a default. See
[11 — Security & Privacy](11-security-and-privacy.md).

### Views

**Stundenplan grid** — the main view, adult and kid registers both:

```
        Mo          Di          Mi          Do          Fr
 1  ┌──────────┬───────────┬───────────┬───────────┬──────────┐
08:00│ Deutsch  │ Mathe     │ Deutsch   │ Sachkunde │ Mathe    │
 2  ├──────────┼───────────┼───────────┼───────────┼──────────┤
08:50│ Mathe    │ Deutsch   │ Sport 🏃  │ Deutsch   │ Englisch │
 3  ├──────────┼───────────┼───────────┼───────────┼──────────┤
09:55│ Musik 🎵 │ Kunst 🎨  │ Sport 🏃  │ Mathe     │ ~~Deutsch~~│
 4  ├──────────┼───────────┼───────────┼───────────┼──────────┤
10:45│ Sachkunde│ Religion  │ Mathe     │ Englisch  │ Vertretung│
    ├──────────┼───────────┼───────────┼───────────┼──────────┤
    │ Hort     │ Hort      │ —         │ Hort      │ Hort     │
    └──────────┴───────────┴───────────┴───────────┴──────────┘
```

- Today's column is highlighted; the current lesson is marked, and outside school hours
  the *next* school day is marked instead. A grid that does not say "you are here" makes
  the reader do the work.
- Every subject carries a colour **and** an icon (NFR-13 — colour alone fails at two
  metres and for a colour-blind reader, and the seven-year-old reads the icon first).
- Cancellations are struck through in place rather than removed. "Die zweite Stunde
  fällt aus" is information; a blank cell is not.
- A phone's five columns are too narrow for names: below 72 px a cell shows the icon over
  the short code, a change as a small icon (Vertretung, Raumwechsel, Zusatz, a note), and
  never a cut word; the tooltip and the lesson sheet carry the full name, room and change.
- On a phone the controls above the grid are one row: the children, "Diese Woche" as an
  icon, and one menu with Schule bearbeiten, Stundenplan bearbeiten and the two ways to
  read a timetable in, so the grid starts on the first screen.
- Ferien weeks render as one wide band across the grid — `Herbstferien · 12.–24.10.`
  and nothing else. Anything more is clutter.

**Detail on the kitchen display.** Tapping a child on the week board opens the same grid,
in the shape of the paper original: numbered Stunden down the left with both bell times
stacked, weekdays across the top, today's column tinted, Vertretung labelled in place,
Entfall struck through, a subject legend underneath, and one line at the bottom naming
tomorrow's school hours and what has to be packed. That last line is the reason the sheet
exists at 21:00; everything above it is the reason it exists at 07:30. See the
[mockup](mockups/kiosk-week-board.html).

**Kid register — "Mein Stundenplan":** today as a vertical list of large cards, each with
subject icon, room and time, the current one enlarged, plus a "Morgen brauchst du:"
footer when tomorrow has a subject with equipment attached (Sport → Sportsachen,
Schwimmen → Schwimmsachen). That footer is the single highest-value thing this module
does for the evening routine, which is why FR-7.12 exists even though it is only a `C`.

*Built 2026-10-16 (FR-7.12 complete):* the equipment of the day's held lessons is in the
projection (`equipment`), shown on the kid's Today, the board's pack strip and the Stundenplan
section; the evening local notification `notify.packing_reminder` (19:00 by default, specs/21)
names it the evening before; Siri and assistants answer it ([12](12-mcp-and-assistants.md)).
The household setting `school.equipment_hint` now switches all of it off: the school loader
(`_shared/school_data.ts`) leaves the subjects' equipment notes out of the projection, so every
app version follows.

### One-off things to bring (FR-7.15)

*Built 2026-11-17, issue #289.* Until now the packing list knew only the equipment of
timetable subjects. A person can now note a one-off thing ("Turnbeutel", "Zettel
unterschrieben", "5 Fr. für den Ausflug") for **one child on one day**. It joins that day's
packing list everywhere the equipment shows — the kid's Today ("Morgen brauchst du: …"), the
Stundenplan section ("Morgen einpacken: …"), the wall's pack strip in a child's detail, the
evening `notify.packing_reminder` and Siri's school answer ("Einpacken: Sportsachen und
Turnbeutel.") — after the subjects' equipment, each thing once. The owner's choices of
2026-11-17: entry from a *Neuer Termin* tile and next to a child's school day, including the
wall's child detail; any child, any day; adults for any child, a child for itself.

- **Entry points.** (1) Calendar → *Neuer Termin* → *Schule* section → tile **Mitbringen**
  ("Für ein Kind, an einem Tag"; EN "Something to bring", FR "À apporter", ES "Para llevar"),
  which opens a small sheet: **Was** (up to 80 characters), **Wer bringt es mit** (only with
  more than one child), **Wann** (Heute · Morgen · Übermorgen · Anderer Tag …, a date picker up
  to a year ahead) and **Hinzufügen**; tomorrow is the default, or the calendar day in view
  when it is ahead. (2) The Stundenplan section under a child's week: tomorrow's noted things
  as chips with an × to remove, and a chip **Etwas mitbringen** for any day. (3) The wall: a
  tap on a child's name opens the child's detail with the pack strip and, while someone is
  acting (has chosen their avatar), the same chips.
- **Rules.** Any child, any day, also a child without a timetable (kindergarten) or a
  Saturday: such a child's Today shows the "Morgen brauchst du" card with the noted things and
  the wall's child detail shows the strip. Who: every adult for any child; a child only for
  itself (the server refuses otherwise); on a shared tablet or the wall someone must be
  acting. The same title twice for the same child and day is kept once; at most 20 things per
  child and day. `school.equipment_hint` ([21](21-household-settings.md)) switches off only
  the subjects' equipment notes, never the noted things. The evening reminder includes them
  (also for a child without a timetable); Siri names them, also on a weekend or without a
  timetable.
- **Server.** Migration `20261117100000_pack_items.sql`: table `app.pack_item` (`profile_id`,
  `on_date`, `title` 1–80, `created_by_profile_id`), RLS forced, view `api.pack_items`,
  `api.pack_item_save(p_actor, p_id, p_profile_id, p_on_date, p_title)` → `{id}` (the same
  title again answers the existing id; a change into a title the day already has merges) and
  `api.pack_item_delete(p_actor, p_id)`; audit rows, broadcast topic `school`, export table
  `pack_item`, feature `pack-items` in `api.server_info`. Errors WW-PACK-001
  `pack_item_invalid` (22023), `pack_item_not_yours` (42501), `pack_item_not_found` (P0002);
  the date must be within 400 days of today. `api.shortcut_context` adds `pack` to its
  `school` part (the MCP/assistant context itself is on hold and untouched). Edge Functions:
  `school-week` answers `pack: [{id, member_id, date, title}]` for its window; `board-week`
  puts each day's `pack` on the day (`fillPack` in `_shared/board.ts`); the loader
  `loadPackItems` in `_shared/school_data.ts` tolerates a server without the view.
  `api_version` stays 1 (additive). pgTAP `supabase/tests/325_pack_items.test.sql`.
- **App.** `PackItem` and `toBring()` (equipment first, then the noted things),
  `BoardDay.toBringOf`, `SchoolWeek.toBringOf` (`week_board.dart`, `school_models.dart`);
  `pack_item_sheet.dart` with `showPackItemSheet`, `PackItemChips` and
  `canNotePackItemProvider`; `packItemsSupportedProvider` hides the tile and the chips on an
  older server, where the packing list shows only the subjects' equipment.

**Week board (kiosk):** the child's row shows the school-day span and only the lessons
flagged `is_notable` — Sport, Schwimmen, an AG, an excursion. Rendering six subjects per
day on a wall display at two metres produces a grey rectangle nobody reads.

### Maintaining it

Realistically this is done twice a year, in a hurry, on a laptop, from a sheet of paper.

- **Grid entry**, not a form per lesson: click a cell, type or pick a subject, tab to the
  next. The whole timetable should be enterable in five minutes.
- **Copy from**: previous term, or the sibling's timetable (same school, same bell times).
- **Column and row operations**: clear a day, shift a day, swap two days.
- **Exceptions are entered from the calendar or the grid** in two taps — long-press a
  lesson → "Fällt aus" / "Vertretung" / "Raum geändert".
- Guardian-only in v1 (Q23, decided; the household setting `school.members_report_changes`
  can open it later). Children read their timetable; they do not maintain it.
- **Starter content** when a school is added: a bell-time template and a German subject
  list with colours and icons ([21](21-household-settings.md#calendar-presence-and-school-m13)).
- **The guided setup** (*built 2026-12-12, issue #388*, [24](24-school-import.md#the-preview)):
  *Stundenplan einrichten* takes a child and a school (or kindergarten, new if need be)
  through the way in, the day's slots one per screen with their overview, and the new
  subjects one per screen, to an overview and *Übernehmen*; it is the way to a first
  timetable from Today's card, the Stundenplan section, the next steps and the editor's school
  question. Every child at a school shares its slots, so a change says what it does to the
  other children's lessons; a kindergarten is **its own school entry** with its own slots
  (several slot sets for one school were weighed and not built).
- **Editing the slots later** is the bell-time list on the school page: lessons, breaks and
  named slots, by time. Saving **numbers the rows by time and moves every timetable's lessons
  (and the changes entered for single dates) with their slot**, so a lesson keeps its time
  when a slot is added before it or its times change.
- **The repair.** Before 2026-12-12 the list numbered by position, so a row added or moved
  out of order left numbers that did not follow the times (a "1. Stunde" at 09:00 and a
  "2. Stunde" at 08:00). A school whose stored numbers do not follow its times is **dirty on
  opening its page**: *Speichern* is offered at once, and saving renumbers by time and moves
  the lessons that stand on the old numbers with their slots. What it cannot repair: lessons
  that were imported *by number* onto an upside-down table keep the time their number had
  and need a re-import (the sheet's own order is the only truth about them). The repair is
  several writes from the app (the slots, then each timetable's lessons, then each dated
  change), not one transaction: a save that stops half way is finished by the next one, and
  between the writes a lesson may show at a wrong time for a moment.

*Built 2026-10-22 ([24](24-school-import.md)):* the term is proposed (the school year around
the week, one tap), a subject typed into a cell is created on the spot, the first school asks
for name and region only and lists the children without a timetable as next steps; a sheet
comes in as text (the assistant the family already has), as a proposal over MCP, or as a photo
read by the family's own server, all through one preview.

### Holidays

Built 2026-10-14. Ferien and bewegliche
Ferientage were hand-entered in v1; the M2 import is built early, and public holidays are new.

**Regions.** A region is a subdivision of the public OpenHolidays dataset
(openholidaysapi.org, ODbL 1.0), to any depth the data has: Germany (Bundesland), Austria
(Bundesland), Switzerland (Kanton, Bezirk, Gemeinde) and Liechtenstein. A school has a
`region_code`; a school's region defaults to the household's (`household.region`, see
[21](21-household-settings.md#household-and-members)), and the picker walks the tree
one level at a time.

**Who fetches what.** The server fetches the data, never the app: `holidays-sync` runs weekly
from `infra/cron/holidays-sync.sh`, and on demand when a member picks a country, which is the
one call with a member's JWT that uses the service role, and only to write the public cache
([03](03-architecture.md#the-service-role-key)). The cache is reference data
(`app.region`, `app.holiday_feed`, see [04](04-data-model.md#holiday-reference-data)); a failed
fetch keeps the last good data and never blocks the household's own entries.

**Public holidays (Feiertage) are automatic.** Nothing is imported. A holiday that covers the
household's region frees the school days of a school in a covered region, appears in the week
board's day header and day detail ("Feiertag · …"), and moves the warm meal to the free-day
slot ([21](21-household-settings.md#meals-m14)). The rule is `app.region_covers`: a nationwide
holiday covers its country; a subdivision holiday covers its own subdivision and everything
below it (`CH-ZH` covers `CH-ZH-ZH-ZH`, but `CH-ZH-ZH-ZH` does not cover `CH-ZH`).

**School holidays (Ferien) are imported, with a preview.** The family picks the feed rows of
its school's region in a preview, the rows are copied into the school's holiday list, and each
imported row is marked "importiert". The copy is ordinary data afterwards: the family may edit
or delete any of it. A feed row is imported once per school, so a second import adds nothing.

**Swiss reality.** Swiss school holidays are set by the Gemeinde, not the canton, and some
Gemeinden differ from their neighbours by a week. The dataset carries the cantonal and district
rules; the Gemeinde is the level the family picks, and where the data has no Gemeinde row the
family enters the dates by hand. The import never guesses a Gemeinde.

**Bewegliche Ferientage** are school-specific and are never in the public feed. They are
always hand-entered: it is four or five dates a year, announced in a letter.

Starter subjects follow the country (German, Lehrplan 21 for Switzerland, Austrian), see
[21](21-household-settings.md#household-and-members).

### Switching the module off (ADR-024)

*2026-11-30, issue #349, migration `20261130113000_module_school.sql`, pgTAP
`355_module_school.test.sql`.* The Stundenplan is the module `school`; a guardian switches it
with `module.school` (Einstellungen → Familie → Funktionen). Off hides, it deletes nothing:
switched on again, every school, timetable and thing to bring is back, and the export carries
them all the time.

**Guarded** (`app.module_guard`): `school`, `school_period`, `school_term`, `subject`,
`timetable`, `timetable_lesson`, `timetable_exception`, `proposal` (the import's proposals) and
`pack_item`. While off, every write to them answers `WW-MOD-001` (hint `module_off`): every
school function, `api.pack_item_save`/`_delete`, `api.proposal_resolve` and the assistants'
`api.mcp_propose`; the photo scan's `api.timetable_scan_claim` requires the module. The
household's devices read none of their rows, so the views, `school-week`, `board-week`,
`occurrences` and the trips' windows project no lessons and no things to bring: the calendar
simply gets no school from its source (see [03](03-architecture.md#module-boundaries)).

**Not guarded**: `school_holiday` (the household's holidays, Ferien and public holidays) and the
holiday cache, because regions and holidays are core: the calendar, the wall and trips read them
whatever the switch says, and the app still reads `api.school_holidays` with the module off.
`timetable_scan_attempt` is a rate limit per account without a household; the claim function
carries the check instead.

**Read as the owner, past the guard**, and therefore changed to skip the school: the ICS feed
(`api.ics_feed` emits no school days), Siri's and the assistant's context (`api.shortcut_context`
and `api.mcp_context`, through `app.school_context`: the school part keeps its shape with empty
lists and its holidays, `pack` is empty, so the answer is "no timetable" rather than an error),
and getting started (`api.getting_started` drops the Stundenplan step).

**No server job** belongs to the module: the evening packing reminder (`notify.packing_reminder`)
is planned on the phone from `school-week`, which answers nothing while the module is off. In the
app the module's providers (`schoolDataProvider`, `schoolWeekProvider`, `openProposalsProvider`,
`canNotePackItemProvider`) answer their empty value without asking the server; the school data
then carries only the holidays.

## Part 2 — presence: regular and flexible

The requirement, in the user's words (the names are the reference household's): *"Appointments
in general should be flexible, e.g. regular to maintain when Sarah is working or flexible
to show when David is travelling for work."*

Two shapes of the same underlying fact — **where is this person, and are they available**
— and they need different input mechanics, not different data models.

| | Regular (a shift rota, a Dienstplan) | Flexible (a business trip, a Dienstreise) |
|---|---|---|
| Changes | Rarely; a pattern that holds for months | Constantly; every trip is its own thing |
| Entry | Once, then adjusted per occurrence | Ad hoc, often at short notice, often uncertain |
| Shape | Weekly or fortnightly rhythm, or a rota of explicit dates | One multi-day span |
| Mechanism | `RRULE`, or an explicit `RDATE` set | A plain start/end, `status='tentative'` while unconfirmed |

Both are `event` rows with `kind='presence'`. See
[ADR-009](adr/ADR-009-event-kinds-and-presence.md) for why this is one table and not two.

### The baseline, and why most days are empty

Before the states: each adult carries a **baseline** — where they normally are — set per
member, and empty until someone sets it. In the reference household it is `home_office`
for one adult and `off` (at home) for the other. It is not an event, it generates no
occurrences, and it never reaches the ICS feed.

**Decided 2026-10-19 (issue #81): the baseline is a usual week.** A part-time adult is in
the office on some weekdays and at home on others; with one place for every day, the
regular days would be loud bands every week. So the baseline is set per weekday
(`app.usual_presence`), in three levels, each optional beyond the first:

1. **One place per weekday**, or none: the weekend is usually free and draws nothing.
2. **Up to three time slots on a day** ("Büro 8–12, Homeoffice 13–17"). A slot without
   times is the whole day and is then the day's only one; slots do not overlap.
3. **Alternating weeks A and B**, anchored on the Monday of a week A
   (`profile.usual_week_anchor`). Not calendar-week parity: a year with a week 53 would
   put two odd weeks in a row and slip the rota. Switching alternating off clears the
   anchor but keeps week B, unused, so switching it on again brings it back.

The board-week function resolves it per day (`_shared/usual_week.ts`). A public holiday
has no usual place, and a presence entry on a day replaces the whole usual day, as
before. On the wall, a run of days with the same single place is one quiet track; a day
of slots shows one slot (today the one covering now, else the next, else the last; other
days the first) and a "+n". The previous app release still reads and writes one place:
`profile.default_presence_*` stays as the week's most common place, and its write fills
Monday to Friday, as the migration did with every existing baseline.

Two things follow, and both matter more than they look:

- **Only deviations are entered.** A normal week is zero input. "Mo + Mi Dienst
  8:30–14:00" is part of the usual week; a Tuesday in the office is one row; a two-day
  Dienstreise is one row.
- **Only deviations are loud.** The week board draws the baseline as a muted chip and the
  deviation as a filled band. Drawing every day of everyone's normal life at full strength
  turns the zone into a solid block in which the one unusual day disappears — which is
  precisely the day someone needed to see.

### "Termine bis 17:00"

`event.busy_until` (FR-1.19) is a second, smaller fact about a day: not where somebody is,
but until when they are unavailable. It exists because the interesting question about a
home-office day is never *ob* but *ab wann* — and because a working parent's own calendar
is the one calendar this system deliberately does not own.

- Entered by hand in v1: one time, on the day, from the person's phone.
- In M3 it can be derived from that person's work calendar, subscribed privately and
  read-only. Only the end of the last meeting would cross into WuselWall — not titles, not
  attendees, not the meetings themselves. That narrow projection is the whole reason the
  field is a single `TIME` and not a nested calendar.
- It renders as a muted second line under the presence chip, and never as an appointment:
  it is a boundary, not an event.

### Presence states

`presence_state` — a small, closed set. German labels are what the household sees:

| Value | Label | Rendered as |
|---|---|---|
| `working` | Arbeitet · Dienst · Büro | Solid band in the member's colour. The free-text label carries the specificity ("Dienst", "Büro Hamburg") — the state set stays closed |
| `home_office` | Homeoffice | Band with a hatch pattern |
| `travel` | Dienstreise | Band with an arrow motif, spanning days |
| `away` | Auswärts | Band, muted |
| `off` | Frei | Band, very muted — visible but never loud |
| `childcare` | Betreuung | Band, used when one adult is covering the children |

Resist adding more. Six states already require six visually distinguishable treatments
that work at two metres; a seventh will not.

### Maintaining a rota

The `RRULE` handles the easy cases and should be offered first, in plain German rather
than as a recurrence editor: *"jede Woche Mo, Mi, Do"*, *"jede zweite Woche"*.

For a rota that no rule describes — the shift plan that arrives as a PDF each month —
`event.rdates` holds an explicit list of dates in one series (RFC 5545 `RDATE`, so it
survives the trip through the ICS feed intact). The UI for it is a **month grid where you
tap the working days**, which is the same physical gesture as marking up the paper roster,
and takes about fifteen seconds a month.

One series, many dates, one title, one colour. Changing a single day uses the same
`event_override` machinery as any other recurring event: swap Tuesday for Thursday, or
drop one day, without touching the rest.

### Flexible and uncertain

A trip that might happen is worth showing. `event.status` maps to the ICS `STATUS`
property:

- `confirmed` — normal rendering.
- `tentative` — dashed border, ~60% opacity, and the label carries a `?`
  (*"Dienstreise Berlin ?"*). Emitted as `STATUS:TENTATIVE`, which Outlook and iOS both
  render distinctly.
- `cancelled` — kept for the audit trail, hidden from every view, emitted as
  `STATUS:CANCELLED` so subscribers actually remove it.

A tentative entry that nobody confirms is worse than nothing, so the reminder job nudges
the owner the evening before a tentative entry starts (`calendar.tentative_nudge`, default
19:00): *"Fährst du morgen nach Berlin?"*
with confirm and delete as the two actions.

### What presence must never do

- **Never appear in the appointment lane.** A presence band is context, not an item on
  the agenda. If "Julia arbeitet" (reference household) competes for space with "Zahnarzt 14:30", the board
  stops being readable.
- **Never generate a notification on its own.** The pattern is known; nobody needs a push
  saying that Thursday is a working day. The exception is the tentative-confirmation
  nudge above.
- **Never count as a conflict.** Presence overlapping an appointment is normal — it is
  what makes the appointment interesting, not a scheduling error to warn about.
- **Never leak by default.** Excluded from new feed tokens (FR-1.16).

---

## German glossary

The UI is German, English, French and Spanish (NFR-14, [AGENTS.md](../AGENTS.md)), with German as the unsupported-language fallback; the code is English. This table is the German side. Fix the pairing
once, in the i18n catalogue, before any of these strings reaches a component:

| Code | UI (de-DE) |
|---|---|
| timetable | Stundenplan |
| period / lesson | Stunde |
| named slot (arrival, pick-up) | Benannte Zeit (Ankunft, Verabschiedung) |
| slot | Zeit |
| subject | Fach |
| term | Halbjahr / Schuljahr |
| cancelled lesson | Entfall |
| substitution | Vertretung |
| room change | Raumänderung |
| extra lesson | Zusatzstunde |
| school holidays | Ferien |
| in-service / closure day | Beweglicher Ferientag |
| after-school care | Hort / Betreuung |
| club, extracurricular | AG |
| presence | Anwesenheit |
| rota / shift plan | Dienstplan |
| business trip | Dienstreise |
| tentative | Vorläufig |
| key appointment | Wichtiger Termin |
| week board | Wochenübersicht |

---

## v1 scope cut

**In:** school, bell times, terms, subjects with colour and icon · one timetable per child
per term, grid entry, copy from previous term or sibling · A/B weeks · lessons, care and
clubs · per-date exceptions (Entfall, Vertretung, Raumänderung, Zusatzstunde) ·
hand-entered holidays that suppress the day · projection into calendar, agenda, kid views
and the kiosk week board · collapsed school-day block in the ICS feed, off by default ·
presence events with six states, RRULE and RDATE patterns, per-occurrence overrides,
tentative status · key-appointment flag.

**Out:** automatic import from WebUntis, IServ, Schulmanager or any school portal ·
imported Ferien feeds (M2) · homework and grades — that is a different application, and
the school already has one · marks, absence reporting, parent-teacher communication ·
equipment reminders (FR-7.12, `C` — do it in M2 if the evening routine still hurts; *built
2026-10-16, see below*) ·
free/busy computation across the household · anything that treats presence as capacity to
be optimised. This is a kitchen display, not a resource planner.
