# AGENTS.md

This repository holds both the planning documents and the code for WuselWall (see
[README.md](README.md)). `specs/` is the specification; `app/` (Flutter), `supabase/`
(migrations, Edge Functions, tests), `infra/` and `server/` hold the implementation.
Setup-plan steps 3, 5, 6 and 8 are built (app shell, identity, online shopping list, the
compose stack) and M1.1 is built, offline outbox included. Onboarding (step 9,
[specs/20](specs/20-onboarding.md), ADR-014 and ADR-018 — self-hosted only, no WuselWall
Cloud) is built: email codes and passwords (E1–E3), households and founder
codes (H1/H2), invitations and pairing (links carry the server and open the app as universal
links and App Links), the join and new-sign-in notices on Today, leaving, deleting and
restoring a family, account deletion and the second-factor reset, localised mail
(`send-email` hook), and ADR-018's server choice: the store app asks for its server
(discovery through the `server-info` function), a server release with `server/wuselwall`
(`server/cloud-init.yaml` installs it on a rented VPS at the first boot), and
`deploy-supabase.yml` for a family's own hosted project (Auth through
`scripts/hosted-auth-config.mjs`, the run verifies its result), and mail is optional (2026-10-26, Q48: without SMTP
Auth autoconfirms, `server-info` says `sign_in.email_code: false`, the app signs up with a password, invitations match
only `app.proven_email`, a guardian's one-time code or `wuselwall password` resets a password; `wuselwall mail` sets up
any SMTP server, Gmail included), and the setup key claims the server (2026-10-30, specs/20 "Claiming the
server": S1 `ClaimPage` checks the key and announces the founder's address with `api.setup_claim`; the Before
User Created hook `app.before_user_created_hook` refuses every other sign-up while no household exists; H1
asks for no key after a claim; the key stays on the device), and after H2 the founder chooses the family's
functions once, on the device that created it (issue #344, specs/20 "Choosing the functions": `FunctionsPage` at
`/welcome/functions`, writing only the `module.<id>` switches that changed). The onboarding journeys J1–J3 are
integration tests (CI's backend job) and screen-count tests (`app/test/journeys`). Built besides: household settings
(specs/21), the shared family display and its week board (specs/09), M1.3a calendar (events,
presence, recurrence expanded in Edge Functions, the ICS feed with tokens, and since 2026-10-24 a read-only month view), M1.3b Stundenplan
(the projection in `supabase/functions/_shared/school.ts`), M1.2 tasks and points, M1.4 meals,
the kid register; regions to any depth and holidays (DE/AT/CH/LI from OpenHolidays, fetched
by the server: public holidays automatic, Ferien imported), several schools, the timetable's
day operations, meal suggestions, the Today tab with the getting-started card, the data
export, one event as a calendar file for another family (FR-1.20, specs/05 "Sharing one event": built on
the device, sent through the share sheet, no server part) and such a file opened in the app (FR-1.21,
"Receiving one": `ics_import.dart`, the import page, `api.event_import` and `app.event.source_uid`, migration
`20261112100000`, feature `event-import`, pgTAP 300), subscribed ICS calendars (FR-1.9: `calendar-import`, read-only occurrences in their
own tables, optionally in the outbound feed), local reminders (Q47), the QR scanner on
`camera` and `zxing2` (Q49), Siri via Apple Shortcuts (M2, specs/12 Part 1: per-person keys
in `app.shortcut_token`, the `shortcuts` function),
the evening packing reminder (FR-7.12, `notify.packing_reminder`), and the usual week
(issue #81, specs/15 "The baseline": a usual place per weekday, up to three time slots a
day and alternating weeks A/B), event templates ([specs/28](specs/28-event-templates.md), 2026-10-25: Neuer Termin opens tiles, built-in, saved and suggested from the family's history by counting in SQL, migration `20261025150000`, pgTAP 245; six school templates for families with a child added 2026-11-14, issue #240; reviewed
2026-11-15, issue #271: playdate, sports practice and cinema replace overlapping generic
occasions, with natural DE/EN/FR/ES and regional German titles), and the school import of [specs/24](specs/24-school-import.md)
(2026-10-22): the proposed term, subjects from the cell, the paste import with its preview,
the retained proposal backend (`app.proposal`, `api.mcp_propose`, `propose_timetable`),
and the photo scan (`timetable-scan` with the optional `ocr` container, RapidOCR on the CPU),
and step 10's slices 1–3 (2026-10-23): members editable (name, colour, avatar picture, kind,
role, order by dragging, "Nicht mehr dabei"), the family (name, time zone, locale) and devices
(rename, last active) on their own pages, and the shopping structure (lists renamed and
removed, categories added, renamed, ordered and removed, catalogue tiles renamed and
forgotten), each page with the Basic/Advanced switch of specs/21.
The shopping list has two modes since 2026-10-31 ([specs/07](specs/07-module-meals-shopping.md)
"Two modes"): Planen in the tab, Einkaufen as a full-screen trip page without the app bar and the
navigation, the last mode kept on the device, the item sheet with a count stepper, pinned tiles,
a seeded `snacks` category, and a category inferred from a new item's name by the server's word
list (`app.shopping_category_for`, marked `category_auto` until a person changes it; the lists
grow in issue #197).
The catalogue grid now ends in a row with a tappable picture preview instead of a thin
sliver (#267/#288, 2026-11-16): `RowPeek` sizes the viewport from the laid-out rows,
including enlarged text. This addresses only the catalogue layout; the remaining native
iOS scroll-container and clipped-page findings stay in #263, with no audit waiver.
Telling the others (2026-11-14, issue #242, [specs/07](specs/07-module-meals-shopping.md) "Telling
the others"): tapping *Einkaufen gehen* records a trip (`app.shopping_run`, `api.shopping_start` /
`api.shopping_leave`, migration `20261114100000_shopping_start_notice.sql`, pgTAP
`305_shopping_start.test.sql`, feature flag `shopping-start`) and the other adults with
`notify.shopping_start` on (default on) get a notice `shopping` on Heute, a banner and, on a
personal phone, a local notification, for a running app only (Q47; a closed app sees the notice when
opened). The owner approved a relay in #243 on 2026-11-15: [ADR-022](specs/adr/ADR-022-encrypted-push-relay.md)
answers Q47/Q38 with optional project-operated encrypted transport, APNs direct for iOS
and FCM for Android. This is the sole transport exception to ADR-018, with no persistent
relay device registry or message history; household backends remain self-hosted.
Approved, not built: #274 owns shopping push implementation, relay operations and physical
closed-phone evidence. Current app behaviour remains local/Realtime until that ships.
A reminder for one event (2026-11-14, issue #256, [specs/05](specs/05-module-calendar.md) "A
reminder for one event", FR-1.22): `app.event.reminder_minutes`, taken by `api.event_save` and shown
by `api.events` and the `occurrences` function (migration `20261114120000_event_reminder.sql`, pgTAP
`310_event_reminder.test.sql`, feature flag `event-reminder`); the editor's *Erinnerung vorher*
(15 minutes to 1 week, whole days for an all-day event), planned on each concerned person's phone
as a local notification in place of their `notify.event_reminder`.
One-off things to bring (2026-11-17, issue #289, [specs/15](specs/15-module-school-timetable.md) "One-off
things to bring", FR-7.15): `app.pack_item` (a title of 1–80 characters for one child on one day,
at most 20 a day, the same title kept once), written by `api.pack_item_save` and
`api.pack_item_delete`, read through `api.pack_items` (migration `20261117100000_pack_items.sql`,
pgTAP `325_pack_items.test.sql`, feature flag `pack-items`); every adult may note for any child, a
child only for itself. The things join a day's packing list after the subjects' equipment (`toBring()`,
`school-week` and `board-week` answer `pack`) on the child's Today, in the Stundenplan section, on the
wall's pack strip, in `notify.packing_reminder` and in Siri's school answer, also for a child without a
timetable; `school.equipment_hint` switches off only the subjects' equipment. Three entry points: the
*Mitbringen* tile in *Neuer Termin* → *Schule*, the chips in the Stundenplan section, and the chips in
the wall's child detail while someone is acting (`pack_item_sheet.dart`).
The guided timetable setup (2026-12-12, issue #388, [specs/24](specs/24-school-import.md) "The preview",
[specs/15](specs/15-module-school-timetable.md) "The pieces", FR-7.16): *Stundenplan einrichten*
(`TimetableSetupPage`, route `/school/timetable-setup`, `features/school/ui/timetable_setup_*.dart`,
state in `application/timetable_setup_controller.dart`, the write in `timetable_setup_writer.dart`,
the draft and plan in `domain/timetable_setup.dart`) takes a child and a school or kindergarten (an
existing one, or a new one named there and created only by *Übernehmen*), the way in (by hand, photo
or PDF, pasted text), the day's slots (an intro with *Passt so* / *Einzeln durchgehen*, one slot per
screen, the whole day), each new subject of an import on its own screen (a sheet's "X" is proposed as
"Unterricht") and an overview with the grid; it replaces the one-page `TimetableImportPage`, and the
school page's first-school form is no longer the first stop. Named slots (`domain/slots.dart`: a
slot like "Ankunft" is a `school_period` of kind `lesson` with a `label`, a cell of it a lesson with
a `title` and no subject, on the weekdays it applies to): real lessons are numbered 1..n by start
time, named slots take the indexes from 15 downward, screens order by time, never by index; the
bell-time list on the school page numbers by time too, moves every timetable's lessons and dated
exceptions with their slot when saved, and offers *Speichern* on opening for a school whose numbers
did not follow its times (the repair is several client writes, not one transaction; lessons imported
by number onto such a table need a re-import). The scan returns `slots` (named rows, breaks) and a
lesson `title` only when the request says `"slots": true` (an older app would extend the bell times
to 15), and a cell with only X is the subject "X" (`_shared/timetable_ocr.ts`; synthetic fixtures
only, no real kindergarten sheet run). A kindergarten is its own school entry with its own slots
(several slot sets per school were not built). No migration, `api_version` unchanged; the guide's
Stundenplan page and its shots `school-first` and `timetable-setup-*` cover the steps.
Trips (2026-11-15, issue #265, [specs/30](specs/30-trips.md), FR-9): adults plan a vacation in one
place. A trip is an idea, planned or fixed (`app.trip`, `trip_member`); what the family finds are
entries (`trip_entry`: transport, stay, rental, activity, note; option, chosen or booked; prices
with their date, times as written on the ticket), compared side by side and tried in combinations
(`trip_combo`, `api.trip_combo_choose`; the checks in `trips/domain/combination.dart`), with packing
lists and to-dos (`trip_check`). A planned or fixed trip owns one all-day calendar entry
(`app.event.trip_id`, tentative, then confirmed with a countdown) that only the trip's functions
change (`trip_event`). Migration `20261115110000_trips.sql`, pgTAP `320_trips.test.sql`, feature flag
`trips`; the `trips` Edge Function proposes time windows from the children's school-free days and
the calendar (`_shared/trips/windows.ts`, read as the caller) and ranks a bundled catalogue of
destinations (`_shared/trips/destinations.ts`) for discovery. The pages live in
`app/lib/features/trips/` and open from the Calendar tab and a card on Today, in the adult
register only; children and the wall see the calendar entry and the countdown. Reads go through
the read cache, so a trip is readable without network.
Photos (2026-12-13, issue #410, [specs/32](specs/32-photos.md),
[ADR-025](specs/adr/ADR-025-photo-sources.md), FR-11): a module (`photos`, off by default) that
shows the family's own pictures from its photo library: a slideshow on the idle family display
(the core slot `boardIdleSlot`, `features/board/ui/board_idle.dart`; never at night), the
memories of the day on Heute and the kid homes, and a trip's pictures on its page and, for some
weeks after it, with the memories (trips contribute through `photoSetsSlot`). Sources are
plug-ins on the server with their own contract (`supabase/functions/_shared/photos/`, Edge
Function `photos`), not ADR-023's: the wall and children may read, nothing is cached or copied,
and a guardian types the library's address, held to public https like a calendar feed. Tables
`app.photo_source` and `app.photo_secret` (write-only key; `base_url` unreadable by a device
role), door `api.photo_request`, migration `20261213120000_photos.sql`, pgTAP
`395_photos.test.sql`, feature flag `photos`. The one plug-in is Immich, written from its
OpenAPI description and not yet run against a real Immich. OneDrive and a public iCloud shared
album are later plug-ins; Google Photos cannot be read by a third party. The demo takes
`&photos=on` and `&slideshow=1`.
Search (2026-11-28, issue #299, FR-10): one matching rule (`app/lib/core/text/search.dart`: folded
words, all of them, title first; `SearchField` in `core/ui`). Einstellungen has a field on its top
page that finds every row of every group, Advanced ones included: choosing one switches the device
to Advanced and opens the group's page with the row in view (`?row=`, specs/21 "Finding a
setting"; the index is `features/settings/ui/settings_search.dart`, built from the groups' map).
Appointments are found by the `search` Edge Function (`_shared/search.ts`, specs/05 "Finding an
appointment": acts as the caller, no migration, feature `search` announced by the functions; one
answer per event, a series with its next date). The search page (`features/search`, `/search`,
specs/09 "Search") opens from the adult home's bar and from the calendar's toolbar and also finds
chores, rewards, recipes and open shopping items on the device. The chores and rewards lists
filter from seven entries on.
Opt-in services ([ADR-023](specs/adr/ADR-023-opt-in-services.md), the same day): weather, place
search, routes and map pictures come from providers a guardian switches on per household under
Einstellungen → Wetter und Karten; none is on by default. A provider is one plug-in file in
`supabase/functions/_shared/services/providers/` (contract in `types.ts`; `open-meteo`, `met-no`,
`nominatim`, `openweathermap`, `meteostat`, `openrouteservice`, `google`); only the server calls
it, through the runner's guarded fetch (declared hosts, https, no redirects), after
`api.service_request` ran as the caller (adults, no kiosk). Keys are in `app.service_secret`,
which no device role reads, and never in the export, the audit or the cache (`app.service_cache`
holds answers without a household). Migration `20261115100000_services.sql`, pgTAP
`315_services.test.sql`, feature flag `services`, Edge Function `services`. A new provider needs
no app release: the app reads the catalogue from the server.
Colour themes (2026-11-15, issue #280, [specs/17](specs/17-design-system.md#themes) "Themes"): the
neutrals are themes a device chooses from, two light (Frisch, Sonnig) and four dark (Blaue Stunde,
Schiefer, Pflaume, Kakao); `Look` and `Palette.look` in `app/lib/app/theme/palette.dart`,
`looksProvider` beside the appearance, one sheet for Settings and for a personal device's first
arrival at home (`features/settings/ui/look_chooser.dart`, specs/20 "The first look"). Member inks
did not change; `test/app/theme_test.dart` runs every contrast check for every theme; the dark
Today header is a twilight. The demo takes `&light=`, `&dark=` and `&firstlook=1`.
Local matching ([specs/29](specs/29-local-matching.md), ADR-021, 2026-10-31): one dictionary
source in `dictionary/*.txt` (six tags incl. de-CH/de-AT) rendered by `scripts/dictionary.mjs`
into `app/assets/matching/dictionary.json` (CI runs `check`) and, on demand, SQL `values`; the
layered pure-Dart matcher and the shared quantity parser live in `app/lib/core/matching/`, the
acceptance corpus in `dictionary/corpus.txt`. Feature 1 (shopping) is in: `dictionary.mjs sql` writes
`supabase/migrations/*_match_words.sql` (table `app.match_word`, the newest file pinned to the render
by the node test), `app.match_dictionary` runs the same layers in plpgsql and feeds
`catalog_icon_for`, `meal_icon_for` (triggers now, no generated columns) and
`catalog_category_keys_for`; `@name` blocks carry categories without a picture; the picker's
`rankTiles` falls back to the matcher and the "Neu" tile shows the matched picture; a person's
category choice is remembered per household in `app.match_correction` (Einstellungen > Einkaufen >
Gelernte Wörter, Advanced, guardians forget).
Starter meals (2026-11-29, issue #321, [specs/07](specs/07-module-meals-shopping.md) "Starter
meals"): `dictionary/starter/meals.txt` holds 60 typical family dishes for each of DE, AT, CH, FR,
ES, IT, GB and US in the four languages, rendered by `scripts/starter-meals.mjs` (CI runs `check`)
into `app/assets/matching/starter_meals.json`. The meal editor offers them for lunch and dinner as
*Ideen* by the country of `household.region` (`meal_ideas.dart`), never a dish the family already
cooks; no server change. Since issue #329 (2026-11-29) each dish also has a picture (an existing
meal picture, chosen at render time), tags (`recipes.txt`: meat/poultry/fish/vegetarian/vegan and
kinds; the editor filters by the first) and what to buy for four servings, referring to the
ingredient inventory `dictionary/starter/ingredients.txt` (217 ingredients, four languages plus
de-CH/de-AT, a shop category); a picked dish is saved as the family's recipe unless the switch is
off. Amounts and tags are untested model knowledge, open to correction.
Wishing on the wall (2026-12-13, issue #407, specs/27 "Wunschessen"): `api.meal_wish_set` takes a
wish from a wall device for whoever is chosen there (migration `20261213110000_wall_wishes.sql`,
feature flag `wall-wishes`; without it the wall's card only tells), and the wish picker proposes
the starter dishes the family does not cook yet as *Ideen*, twelve at a time.
Who is here (2026-11-28, issue #306, [specs/09](specs/09-clients-and-ux.md#who-is-here) "Who is
here"): on a shared device and the wall the avatars no longer sit in a band under the page.
`ActingProfileBar` floats, placed by `WithActingProfileBar`: a soft-edged dock asks while nobody is
chosen, then leaves, and a button at the bottom end (avatar, name, a door; `actingDone`) gives the
device back to nobody. The page reads the covered room as `MediaQuery` bottom padding. The demo has
`?scenario=tablet` (a shared tablet in the adult register).
Settings on shared devices (2026-12-13, issue #399, [specs/09](specs/09-clients-and-ux.md)
"Settings on a shared device"): an adult verifies their own PIN before the Settings visit
opens. Guardians see what the device can change; adult members and children see their
self-service settings. The visit ends on exit, expiry or a profile switch. A personally
signed-in adult sets the PIN in Account & security. The server's `adult-settings-pin`
feature extends the existing PIN RPCs to adult members without granting guardian privileges.
Event pictures (2026-11-29, issue #318, specs/27 "Choosing the picture"): 158 pictures in seven
groups (`eventIconsByGroup`, holidays, appointments and instruments among them); the editor and
the trip sheet show a short row of the family's own (most recent, then most used) and common
pictures, and *Mehr* opens a full-screen chooser with a search over names and dictionary words
(`features/calendar/ui/event_icon_picker.dart`), its groups as tabs at the bottom, swiped through sideways.
Proposals while typing (2026-11-14, issue #239, specs/05 "Proposals while typing"): an event's
title and place and a chore's title propose what the family entered before (`SuggestField` in
`core/ui`, ranked by `core/text/suggest.dart` from `api.events` and `api.task_definitions`; no
server change).
A tap on a free time (2026-11-29, issue #335, FR-1.23, specs/05 "A tap on a free time"): in the
day, three-day and week grids a tap on a day's free room marks the half hour with a plus and a
second tap on the mark opens *Neuer Termin* for that day and time (two taps, so a touch meant
to scroll opens nothing; `CalendarBoard.onNewEvent`, `EventEditArgs.startMinute`; no server change).
Back to today (2026-12-12, issue #391, FR-1.25, specs/05 "Back to today"): the calendar keeps the
day in view only while in use; after more than 30 minutes without a look or a touch (background,
another tab, or open and untouched) it shows today again in the chosen view
(`CalendarViewNotifier.shown`/`rested`, `calendarRestsAfter`; no server change, no setting).
The birthday list (2026-11-29, issue #338, FR-1.24, [specs/27](specs/27-family-rituals.md#the-birthday-list)
"The birthday list"): birthdays of people outside the household, never called members
(`app.birthday_entry`, `api.birthday_entries`, `api.birthday_entry_save` / `_delete`, migration
`20261129110000_birthday_list.sql`, pgTAP `330_birthday_list.test.sql`, feature flag
`birthday-list`). Adults keep it under Einstellungen → Familie → *Geburtstagsliste*
(`app/lib/features/birthdays/`) or make a new event an entry with the editor's *Als Geburtstag
eintragen*. The day, three-day and week grids, the month view and the wall's day header name
them with the age; `rituals.countdown_birthday_list` (off by default) and an entry's own
`countdown` decide the Vorfreude. Not in the calendar feed, the search or Siri yet.
Notifications that arrive (2026-12-12, issue #390, [specs/09](specs/09-clients-and-ux.md#asking-for-notifications)
"Asking for notifications", specs/21 "Notifications"): Einstellungen has a group *Benachrichtigungen*
on a personal phone (`SettingsGroup.notifications`; `/settings/reminders` leads there). Its first row
(`NotificationAccessTile`) is the phone's state: allowed, not asked yet, or refused
(`notificationAccessProvider`; a no is remembered in `ReminderPromptStore`, since neither system
reports it), with the system prompt after a tap, the steps and the system settings after a no, a
test notification and Android's access for reminders on time. Under it one section per subject. Every
personal phone is offered notifications once in a sheet on arriving at home (`NotificationPrompt`, also
on a child's own phone, not on the arrival that offers the colours), and the event editor says when a
chosen reminder cannot come (`NotificationOffHint`). `notify.birthday_reminder` (migration
`20261212100000_birthday_reminder.sql`, 08:00 by default) says the other members' and the birthday
list's birthdays on their morning. `NotificationScheduler` schedules exactly where Android allows it
(`SCHEDULE_EXACT_ALARM`, else inexactly), names one channel per kind (`NotificationChannel`; a module
names its own beside its planner or host), shows the launcher icon's one-colour layer in the status
bar, and a new plan cancels only what is still pending (`cancelPending`; a `Reminder` has a stable
`id`). The demo takes `&notifications=ask|off|late`, and `--dart-define=DEMO_NOTIFICATIONS=device`
uses a phone's own notifications. Not checked on an iPhone; the checks are N1–N8 of the release
checklist.
Web accessibility completion (#268/#261, 2026-11-16): refused calendar imports offer the
existing localized Close action alongside any trip-import action; settings row actions
are separate accessible controls. The original full Chromium capture passed all 2,693
cases; current qualification still keeps genuinely undersized and nested controls blocking.
Its refusal fixture now has no events (multiple events can go into a trip), and browser
readiness requires the exact refusal text/title plus only the localized Close action.
The simple view (2026-11-28, issue #298, [specs/09](specs/09-clients-and-ux.md) "The simple
view" and "What a child sees", FR-5.21/5.22): a child under twelve, or without a birthday, gets
`KidSimpleHome` on every device once chosen (the wall and the tablet for everyone turn into the kid
register for them: `uiRegisterProvider` is the register on screen, `deviceRegisterProvider` the
device's own); every child sees only their own appointments for today and the next three days;
`household.kid_shopping` and the new `household.kid_calendar` (migration
`20261128100000_kid_calendar.sql`, on by default, a server without the row counts as on) also apply
to a shared device with nobody chosen (`features/kid/application/child_view.dart`).
A restart without network (step 10.6, issue #128, 2026-11-10): reads given a `cacheKey` in
`ApiClient` keep their last good JSON answer in a second drift database
(`app/lib/core/cache/`, ADR-006's read cache) and fall back to it on a network failure only:
the device's own record, the board week and the kid day. The wall's header and the
`StaleStrip` on the kid and adult homes say since when (FR-8.10). Read-only: every write
except the shopping outbox still needs the server.
MCP and AI assistant work is **on hold** (2026-10-24), removed from the app UI and active
milestones. The backend, keys and proposal data are retained for compatibility; existing
MCP clients are not disabled. Siri/automations, structured timetable text import and the
server's photo/PDF scan remain. Resume only by an explicit product decision; see
[the deferred-work record](specs/deferred/mcp-and-ai-assistants.md) and
[specs/23](specs/23-roadmap-after-alpha.md#on-hold--mcp-and-ai-assistants).
The current language scope is DE/EN/FR/ES throughout the app and server responses, with
one installation-selected email language (NFR-14); release evidence remains a separate gate.
`scripts/local-pgtap` runs every migration and pgTAP suite on a throwaway local Postgres (no
Docker). The server runs four scheduled jobs: `tasks-nightly`,
`holidays-sync` (weekly), `calendar-import` (hourly) and `household-purge` (daily). Next: follow the four milestones in
[specs/13](specs/13-roadmap.md): (1) everyday essentials, the remaining journey gaps of
[step 10](specs/16-setup-plan.md#step-10--journey-gaps-before-launch-m15); (2) a lighter day,
[step 11](specs/16-setup-plan.md#step-11--a-lighter-day-m15), built 2026-10-24: Wusel drawn in code
(`app/lib/core/wusel/`, goldens in `app/test/golden/`; since 2026-10-26 also on the move in the kid register and on the wall: `WuselStage`, `WuselRig`, tilt through `sensors_plus`, specs/25), module bands, the wall's sky, occasions and pixel shift,
celebrations with synthesised sounds (`scripts/sound-effects.mjs`), birthdays, Vorfreude, traditions,
Wunschessen, the Tischfrage (decks by age in `app/assets/table_questions/`) and the Wochenrückblick
(migrations `20261024100000`/`20261024110000`, pgTAP 235); screenshots hold still with `?still=1`; (3) qualify the candidate, run the
two-week family Alpha and act on its findings; (4) safe releases and readiness for other
families. Steps 10.1–10.3 and the release-checklist document are built; checklist evidence
is still open. The former M2/R1–R4 lists are no longer separate schedules; later candidates
live in [specs/23](specs/23-roadmap-after-alpha.md). Merged migrations and functions reach a live server after a backup
(`scripts/remote-backup.sh` first); a server with mail sets `ENABLE_EMAIL_AUTOCONFIRM=false`, one without sets it
`true` (`wuselwall mail` checks which).
Onboarding journey finish (#129, 2026-11-10): H1 saves local name/colour/examples drafts
per server and account, clears them on success/sign-out/invitation, and excludes codes.
A sole guardian account sees a TOTP recovery warning before enrolment; Today counts OS
notification permission as a completed step. The adult register uses a rail from 840
logical pixels and preserves the selected tab through Settings Back and resizing.
Passkeys default off pending native verification (`ENABLE_PASSKEYS` is verification-only,
fixed-server builds). Legacy wizard/enrolment retirement stays conditional in #221;
website deletion/progress work is tracked separately in wuselwall-website#17. Native and
publication evidence remain release gates; see specs/release-checklist.md's #129 review.
The second security review ([specs/19](specs/19-security-and-architecture-review.md) "Second
review", fixed 2026-11-02) hardened the flows around the perimeter: the Send Email Hook mails each
email-change code to its own address and `app.proven_address` records what was proven; links never
plant a session and a server is confirmed before the app connects; guardian resets and account
deletion need a fresh sign-in and `aal2`; task instances are materialised by the server only; rate
buckets count failures with a client key Envoy sets; recurrence rules are walked by a bounded
engine; server releases are signed (minisign) and verified by `wuselwall update`.

**Never describe a particular operator's server in a committed file** — not a host, path,
SSH alias, machine or the fact that someone runs one. Placeholders (`example.org`) in
committed files; real values in git-ignored files (`scripts/remote.env`,
`app/env/dev.json`, `CLAUDE.local.md`) or CI variables and secrets.

## Development workflow

The whole process is in [CONTRIBUTING.md](CONTRIBUTING.md); these are the rules an agent
follows without being asked. Two skills hold the steps. Read the skill before doing what it
covers:

| Skill | Read it |
|---|---|
| [request-to-pr](.agents/skills/request-to-pr/SKILL.md) | before the first edit of every request, and again when the work is ready to commit |
| [pr-screenshots](.agents/skills/pr-screenshots/SKILL.md) | whenever a change alters what a family sees |

The skills live in `.agents/skills/<name>/SKILL.md`; `.claude/skills/<name>` links to each
one. A new skill gets its folder, its link and its row in this table
(`scripts/repository-boundaries.test.mjs` checks all three).

- **Every request that changes a file is worked in its own worktree and ends in a pull
  request.** Cut the worktree under `.worktrees/` from `origin/main`, on a new branch; leave
  the main checkout and other worktrees alone. Commit, push and open the pull request
  without being asked: the request is not finished before the pull request exists. `main`
  itself takes changes only through a pull request (required checks, squash only, no
  administrator bypass).
- **A pull request that changes a screen shows it.** Before/after pictures go in
  `pr-screenshots/<branch>/` on the pull request's branch and nowhere else: that folder is
  in no build ([pr-screenshots/README.md](pr-screenshots/README.md)).
  `node scripts/pr-screenshots.mjs` prints the Markdown for the description. Demo data only.
- **A feature or a fix needs an issue in a release milestone before the code.** Find the
  issue or create it (`gh issue create --label enhancement --milestone v1.12.0`, or `bug`),
  with the outcome and acceptance checkboxes. Milestones are releases (`v<app version>`);
  the open one with the lowest version is the next release
  (`gh api repos/{owner}/{repo}/milestones --jq '.[].title'`). If the right release is not
  yours to choose, create the issue without one (it gets `needs-triage`) and ask.
  Documentation, chores, CI and dependency changes need no issue.
- **Name the branch by type**: `feat/<issue>-<slug>`, `fix/<issue>-<slug>`, `docs/…`,
  `chore/…`, `ci/…`. The prefix sets the pull request's type label, and the label sorts the
  release notes.
- **Open a pull request with the template**: a plain-sentence title without a prefix (it
  becomes the commit on `main` and a line of the release notes), `Closes #<issue>` for a
  feature or a fix, and what was run under "How it was checked". Do not set labels or the
  milestone by hand: the `triage` workflow takes them from the branch and the issue.
- **All five required checks must pass**: `app`, `scripts`, `audit` (ci), `required`
  (backend-ci) and `pr-policy` (the issue and milestone rule). Read a failing check and fix
  its cause; never weaken a check, a ruleset or [scripts/github-settings.sh](scripts/github-settings.sh)
  to get a change through. `gh pr merge --squash --auto` merges when they pass; merge only
  when the owner asked for the merge.
- **CI selects work by inputs** (`scripts/ci-changes.mjs`): docs-only PRs skip Flutter,
  UI-only changes skip database integration, and unknown paths/diff failures run full.
  Keep the five required names above; `app` and `required` always report and reject
  failed/cancelled/skipped selected work. Detectors, aggregates, audit and Deno run on
  GitHub-hosted runners; Flutter and Docker/SMTP jobs stay on the build fleet.
  Guide PRs run `npm run docs:check:source` and build without screenshots; main/manual
  docs and candidate qualification run the complete four-language/light-dark matrix.
  Beta/live schema 3 qualification requires quality, backend and guide evidence for the exact
  SHA before signing; regenerate older artifacts. Candidate quality-only reuse skips
  duplicate app work because strict Flutter and production jobs already own it.
- **A release is cut by the `release` workflow**, never by pushing tags by hand:
  `gh workflow run release.yml -f dry_run=true` prints the plan, `-f dry_run=false` creates
  the tags `v<app>` and `server-v<server>`, the GitHub releases with generated notes, starts
  the gated builds and rolls the milestone over. Cut a release only on the owner's request.
  Release tags are never moved or deleted; a bad release is followed by a patch release.
- A new workflow pins its actions to commits, declares `permissions`, and keeps write tokens
  and secrets away from jobs that run a pull request's code. Repository settings change in
  `scripts/github-settings.sh` and `.github/rulesets/`, then on GitHub by running the script.

## Release stage

WuselWall is in alpha. `qualification/release-policy.json` selects the release stage;
see [the release runbook](specs/releasing.md). App/server publishing shares a gate for
ordinary app/security/web-smoke and disposable-backend CI, reusing passing default-branch
runs for the exact commit. Full UI/native qualification and protected promotion are
optional during alpha and required in beta/live. Keep the exhaustive suite and its strict
validators. The two-week trial and public-readiness checklist are milestone evidence,
not prerequisites to repeat for every alpha patch. Backup-first live migrations and
signing safeguards still apply.

## Architecture rules

See [specs/03-architecture.md](specs/03-architecture.md),
[ADR-010](specs/adr/ADR-010-flutter-and-self-hosted-supabase.md) and
[ADR-013](specs/adr/ADR-013-self-hosted-compose-stack.md).

- **Household backends are self-hosted** ([ADR-018](specs/adr/ADR-018-self-hosted-only.md)):
  every family runs its own server, and the store app connects to whichever server a
  household chooses. [ADR-022](specs/adr/ADR-022-encrypted-push-relay.md) approves only an
  optional encrypted push transport run by the project (not built, #274), with provider
  credentials there and no persistent relay registry/history. It does not host households.
  A live server holds a family's data: before any migration back it up;
  never run `supabase db reset` against it; never run the Dart integration test against it
  (it creates households and revokes devices — CI and throwaway stacks only). Keys come
  from the git-ignored `supabase/.env`.
- `supabase/` is the server other families install (ADR-018): keep it portable to any
  Supabase stack, including an operator's own hosted project — no dependence on superuser
  rights or on self-hosted-only features without noting it in ADR-013. A migration that
  changes the app–server contract raises `api_version`; each app release supports the
  current and the previous one, so never assume every server runs the latest release.
- No household's server is hard-coded in the app either: the store app has no default
  backend, and the project runs no server of its own. Passkeys only in builds that name their own server.

- Tables live in the `app` schema and are never exposed. PostgREST exposes only `api`:
  `security_invoker` views for reads, one function per write use case.
- Every `api` write function starts with `app.actor(p_actor_profile_id)`, which
  establishes household, device, acting profile and origin — the SQL equivalent of an
  explicit actor context. It writes its audit row with `app.audit()` in the same
  transaction.
- Every `app` table has RLS enabled **and forced**, and every policy has pgTAP tests for
  the cross-household, revoked-device and unauthenticated cases. RLS is the perimeter:
  the anon key ships in the apps.
- Domain errors are raised with a stable code (`WW-<MODULE>-<NNN>`) and mapped to typed
  `Failure`s in the app's `core/errors.dart`; repositories return `Result<T, Failure>`.
- The Flutter app contains no business rules. Widgets call repositories; repositories
  call `api` views, `api` functions or Edge Functions — never a table.
- Edge Functions forward the caller's JWT. The service-role key is only for functions
  without a user (ICS, Shortcuts, MCP, enrolment, jobs) and for the two account-administration functions
  of ADR-014 (`account-delete`, MFA reset), which verify the caller's JWT and act only on
  that caller (or, for the reset, a co-guardian), with a comment at each use. Two more,
  inside a user's request: `holidays-sync` verifies the member's JWT and writes only the
  public holiday cache; `calendar-import` verifies the guardian's JWT and stores only that
  one calendar.
- Migrations are forward-only and must stay compatible with the previous app release.
- **Features are core or modules** ([ADR-024](specs/adr/ADR-024-modules.md), 2026-11-29;
  the map is `scripts/module-boundaries.json`). Modules: `tasks`, `shopping`, `meals`,
  `school`, `trips`, `rituals`, `services`, `assistants`; the calendar, the birthday list,
  birthdays, Wusel with celebrations, holidays and Ferien (core data in `features/region`,
  with the family's holidays page) and the shells (home, Today, calendar, wall, kid home,
  search, reminders, Settings) are core. A module imports core, itself and the modules it
  names under `requires`/`uses`, the latter only through their **public file**
  `features/<folder>/<id>.dart` (one per module, exporting by name exactly what the modules
  that use it need; since 2026-12-01); core never imports a module; `app/lib/core` imports no
  feature. Two modules meet through a contract (needs an answer) or an event (announces a
  fact), never through each other's tables, providers or widgets.
  `scripts/module-boundaries.test.mjs` checks the imports; its allow-list
  (`scripts/module-boundaries.allow.json`) is empty since 2026-11-30 and stays empty (the test
  fails on any entry): a shell that needs a module's part declares a slot, two modules use a
  contract. A new feature folder goes into the map. A module's manifest is
  `features/<folder>/<id>_module.dart` (`FamilyModule`), listed in `app/lib/app/modules.dart`.
  Every shell reads slots: it declares `ModuleSlot<T>`s in
  `features/<shell>/application/<shell>_slots.dart` and reads them with `ref.slot(...)`; a
  module's part of a shell lives in `features/<module>/contributions/<shell>.dart`
  (`final List<Contribution<Object?>> <module><Shell>Contributions = [...]`, spread into the
  manifest), its pages in `features/<module>/<id>_routes.dart` (`FamilyModule.routes`, which
  the router takes only while the module is on; a link to an off module's page, or to no
  page at all, goes home). A core screen opens a module's page only through something the
  module contributed. The family's switch is the setting
  `module.<id>` (Einstellungen → Familie → Funktionen); a module's settings are tagged in
  `moduleOfSettingKey`/`modulesOfSettingKey`. On the server a module's migration calls
  `app.module_guard('app.<table>', '<id>')` for each of its tables (writes refuse with
  `WW-MOD-001`, devices read nothing, data stays) and its jobs skip households where
  `app.module_on` is false. All eight modules' tables are guarded (migrations
  `20261130110000`–`20261130117000`; the functions several of them changed are combined in
  `20261130120000_modules_together.sql`), and each module's own providers are idle while it is
  off. Holidays are not guarded; `20261130130000_holidays_core.sql` imports Ferien by the
  family's region for the whole household (feature `household-holidays`), and the import for
  one school skips what the household already has for every school
  (`20261201090000_holiday_import_once.sql`). The wall draws no footer bar while no footer
  entry has anything to show (except at night, for the night sign), and the week takes its
  room (specs/09 "An empty footer is left out"). Another module puts items on a shopping list only through the intake contract
  `app.shopping_intake`; pausing Ämtli costs no joker and breaks no streak (`app.tasks_pause`).
  A migration that updates a guarded table for every household (a backfill) must disable the
  `module_guard` trigger around that update, or it fails for families that switched the module
  off.
- **No household is hard-coded.** Anything one household would answer differently from
  another is a setting with a curated default ([specs/20](specs/21-household-settings.md)):
  a `setting_definition` row written by a migration, read through `api.settings`. Never
  assume the number of members, their ages, the region or the schools. Lukas, Sabine, Lotta
  and Hanna are the reference household — fine in examples, mockups, demo and seed data,
  never in logic or tests that would fail for another family.

## App conventions (`app/lib`)

- `app/` bootstrap, router, themes per UI register; `core/` shared plumbing (config,
  `Result`/`Failure` and the error mapper, `ApiClient`, secure session storage,
  connectivity, Realtime invalidations, l10n helpers, shared widgets);
  `features/<module>/{data,domain,ui}`. `features/system` is the reference feature.
- Widgets never call Supabase. A repository takes an `ApiClient`, calls `api` views and
  functions, and returns `Result<T>`; providers `unwrap()` it so `AsyncValue` carries
  the `Failure`. Render with `AsyncValueView`.
- Colours come from `app/theme/palette.dart` through `Theme.of(context).colorScheme` and
  `context.ww` (member colours, paper tints, points) — never a `Color` literal in a
  widget. Values and rules: [specs/17-design-system.md](specs/17-design-system.md).
- A time of day is asked with `showTimeWheel` (`core/ui/time_wheel.dart`, specs/17 "Choosing a
  time"), never with `showTimePicker`.
- Configuration comes from `--dart-define-from-file=env/<name>.json` — never `dotenv`,
  never `kDebugMode` branches for URLs or keys.
- Developer-only screens are gated with `kDebugMode` and must not exist in release.
- Realtime callbacks receive the whole envelope: read `message['payload']['topic']`.
- pgTAP against a server's compose stack: `scripts/remote-pgtap.sh` (`supabase test db`
  cannot mount local files into a remote Docker host). Tests clear their own state inside a rolled-back
  transaction, so they pass on a database that already has data.
- Run `flutter analyze` and `flutter test` before finishing, and `scripts/remote-pgtap.sh`
  after backend changes. The integration tests (`flutter test test/integration
  --dart-define-from-file=env/ci.json`) run in CI on a throwaway stack, or locally against
  one (`npx supabase start` with Docker on the laptop) — never against a live server.
  A server from a checkout runs the official compose stack (`infra/supabase`), driven by
  `scripts/remote-stack.sh`, with migrations through `scripts/remote-migrate.sh`; a server
  from a release is driven by `server/wuselwall` (see specs/10).

## Marketing website (separate repository)

The private `wuselwall/wuselwall-website` repository owns the Astro marketing site,
legal pages, well-known app-link files, screenshots and independent website CI/CD.
This app repository does not build or deploy it. See
[ADR-019](specs/adr/ADR-019-website-repository-and-docs-pages.md) and the
[cutover plan](specs/website-and-docs-migration.md).

When a feature or next step changes, update this repository's status and roadmap,
and coordinate a separate bilingual public-progress change in the website repository.
Do not require access to the private marketing repository to build or contribute to the
app/backend/docs. Export screenshots from this repository explicitly; the marketing
repository keeps its own committed copies and never checks out private app source in CI.

## End-user documentation (`docs/`)

VitePress site in German (root), English (`/en/`), French (`/fr/`) and Spanish (`/es/`),
written for the family, not for developers (the specification is `specs/`).
`.github/workflows/docs.yml` publishes at `https://docs.wuselwall.app/` from this public
repository. Actions Pages, the custom domain and HTTPS are enabled;
`DOCS_PAGES_ENABLED=true`. The first deployment and live checks passed 2026-10-24
(see [cutover status](specs/website-and-docs-migration.md#activation-status--2026-10-24)).
The website's links and privacy text switch together in its own repository. Keep the old
`wuselwall.app/docs/` links working for older app releases; their path- and query-preserving
redirects are a separate operator change. Screenshots come from the Flutter web
demo (`app/lib/main_demo.dart`, in-memory data) driven by Playwright
(`docs/tools/screenshots.mjs`): every shot in all four languages and both themes (`name.png`,
`name-dark.png`). They are build output, not committed: `npm run docs:screenshots` makes
them locally. Pages show them with `<Shot name="…" alt="…" />` (add `wide` for tablet and
wall shots), never a plain `<img>`; `npm run docs:check` fails when a page uses a shot the
script does not take. `npm run docs:check:source` validates capture definitions without PNGs for fast PRs;
`npm run docs:dev` previews, `npm run docs:build` checks links. Main/manual docs and release
qualification still generate and validate every screenshot before publication.
**When a screen or a label changes, update the matching page in all four languages; a new
screen gets its shot in `screenshots.mjs`.** Playwright's Chromium needs
`sudo npx playwright install-deps chromium` once on the development machine.

## Localization

All user-facing application and server-response text must exist in **German, English,
French and Spanish**, in the same change. This is not deferred to a later milestone.
The family guide now covers DE/EN/FR/ES; marketing/legal translations in the separate website
repository now cover DE/EN/FR/ES (issue #6, publication separately gated).

- Shipped locales are `de`, `en`, `fr` and `es` (NFR-14, see [specs/02-requirements.md](specs/02-requirements.md)).
  The app follows the device language, including regional variants; unsupported languages
  fall back to German. New families store `de-DE`, `en-GB`, `fr-FR` or `es-ES` accordingly.
- Code, comments and developer documentation stay in English; family guides cover DE/EN/FR/ES.
- Strings live in `app/l10n/app_en.arb` (template) and `app/l10n/app_{de,fr,es}.arb`, generated with
  Flutter `gen-l10n` and read through `context.l10n` (see
  [specs/09-clients-and-ux.md](specs/09-clients-and-ux.md#language)). No literal string may land
  in a widget, even as a placeholder — add the key to all four ARB files in the same change.
  Test key/placeholder parity, ICU formatting and locale resolution; check FR/ES layouts
  and native permission prompts, not just generated files.
- This covers UI copy, error messages, notifications, ICS summaries, and the MCP and
  Shortcuts responses (see [specs/12-mcp-and-assistants.md](specs/12-mcp-and-assistants.md)) —
  anything a household member reads or hears from the app. Server-side strings live in
  `supabase/functions/_shared/`, one message file per language. iOS permission prompts live
  in `app/ios/Runner/{de,en,fr,es}.lproj/InfoPlist.strings` (Info.plist keeps the German text).
- Email is the exception to device/household language selection: every message uses only
  the installation's `MAIL_LANGUAGE` (`de|en|fr|es`, German when unset), including its subject
  and both body parts. Hook and SMTP templates must agree; never derive mail language from
  recipient metadata. Install/update/language-change tests must preserve keys and the
  selected language. See [specs/10](specs/10-deployment-and-ops.md#email-setup).
- FR/ES app privacy/legal links deliberately fall back to existing English website pages.
  Keep this fallback until the separate website release publishes its localized legal pages.
  Both the explicit website export and default family-guide screenshot matrix cover all four locales.
