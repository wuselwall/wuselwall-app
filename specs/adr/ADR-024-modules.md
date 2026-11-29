# ADR-024 — Modules: features a family switches on and off, with declared boundaries

**Status:** Accepted · 2026-11-29 · Decided in issue #333; built in phases (#341 this ADR and
the boundary test, #342, #343, #344, #345). Replaces the table "Module boundaries" of
[03](../03-architecture.md#module-boundaries); adds the `module.<id>` settings to
[21](../21-household-settings.md#functions). Q6 of [14](../14-open-questions.md) is untouched.

## Context

The app grew feature by feature: Ämtli, the shopping list, the meal plan, the timetable, trips,
rituals, weather and maps, Siri. Two things were missing.

**A family cannot leave a feature out.** A family that wants the calendar and the shopping list
still gets six tabs. The only switches are two written by hand for children
(`household.kid_shopping`, `household.kid_calendar`).

**The features know each other.** `features/<name>/{data,domain,ui}` exists and the adult home
takes one `HomeSection` per feature, but the list of features is closed in the shells (the tab
enum, the settings groups, Today, the wall, the kid home, search), and features import each
other's providers and widgets. On 2026-11-29 the boundary test of this ADR counted 79 files
that import across a boundary it now draws. On the server the meal plan writes shopping rows
itself.

## Decision

1. **Modules are compiled in.** A module is a feature the project writes, shipped in the app
   and in the server's migrations. No code is loaded at run time, and a third-party plugin path
   is not a goal. (The stores forbid downloaded code; third-party SQL would sit inside the RLS
   perimeter; every text exists in four languages and three registers.)

2. **Core is not switchable.** Core is: identity and accounts, the household and its members,
   devices and pairing, invitations, Settings, **the calendar** (events, presence, the usual
   week, templates, the month view, sharing one event, the ICS feed and subscribed calendars),
   **Wusel** with celebrations and sounds (his behaviour is a matter of settings), regions and
   holidays, reminders, and the shells: the home, Today, the wall, the kid home, search, export.

3. **The modules** are: `tasks` (Ämtli), `shopping` (Einkaufen), `meals` (Essen), `school`
   (Stundenplan), `trips` (Reisen), `rituals` (Rituale, birthdays included), `services` (Wetter
   und Karten) and `assistants` (Siri and the assistants, one module). A later feature arrives
   as a module (pocket money, #346).

4. **A module declares itself in a manifest.** It names its id, the modules it `requires`
   (must be on) and `uses` (used when on), and its *capabilities*: a tab of the adult home,
   cards on Today, zones on the wall, tiles on the kid home, its own group in Settings, its
   notification kinds and notices, its search source, its routes, its tiles in "Neuer Termin",
   its getting-started steps, and the contracts it offers. Each capability is a small interface
   owned by the shell that shows it. A shell reads the list of enabled modules and names none.

5. **A module's settings are its own group**, present only while the module is on. The same
   holds for its notification settings and its rows in the settings search.

6. **The switch is per household**: a setting `module.<id>`, changed by a guardian. The server
   enforces it (the module's write functions refuse with `WW-MOD-001`, its reads are empty, its
   jobs skip the household); the app follows it. The per-audience switches for children stay
   and combine with it. There is no switch per device or per person.

7. **Off keeps the data.** Switching a module off hides it; switching it on brings everything
   back. The export still contains it. There is no "switch off and delete".

8. **Defaults.** Existing families keep every existing module on. A new family chooses its
   functions when it creates the household. A module that arrives in a later release starts
   off, also for existing families.

9. **Modules meet in two ways only.**
   - A **contract** when one module asks another to do something and needs the answer, or
     both must succeed together: a small published interface (an `app` function on the server,
     an abstract class behind a provider in the app) that is absent while its module is off.
     Recipe → shopping list is a contract: shopping publishes an intake; the meal plan calls it
     and shows its button only when someone offers it.
   - An **event** when a module announces a fact and does not care who listens: "a chore was
     ticked off" (the celebration listens). On the server one dispatcher, `app.emit(topic,
     payload)`, calls the handlers of enabled modules in the same transaction; there is no
     event table. In the app a typed in-process stream.

   Never through another module's tables, providers or widgets. *Needs an answer or must
   succeed together: contract. Nice to know: event. Needs the other module's tables: extend its
   contract.*

10. **The boundary is tested.** `scripts/module-boundaries.json` says which folder of
    `app/lib/features` is core and which belongs to which module.
    `scripts/module-boundaries.test.mjs` (CI's `scripts` check) fails when
    - a module imports a module it names in neither `requires` nor `uses`,
    - a core feature imports a module, or
    - `app/lib/core` imports a feature.

    `app/lib/app` (bootstrap, router, the list of modules) may name every feature. Imports
    that broke these rules on 2026-11-29 are on an allow-list
    (`scripts/module-boundaries.allow.json`) that only shrinks: the test also fails while a
    fixed import is still listed. From #342 on, a feature has one public file and an import
    past it fails too.

## Compatibility

- A server without the module catalogue counts as "everything on"; the app shows no switches.
- An older app against a server where a module is off still shows the tab; reads come back
  empty and writes fail with `WW-MOD-001`. The migration that brings the switch raises
  `api_version`.
- Existing migrations are not moved. Ownership on the server (tables, `api` functions, setting
  prefixes, error prefixes, Realtime topics, Edge Functions, pgTAP files) is a list checked by
  a test, introduced with the first switch (#344).

## Alternatives considered

- **Run-time plugins by third parties.** Not possible on iOS, unsafe inside a family's
  database, and nobody is asking for it.
- **Events only between modules.** Full decoupling, but "add these ingredients" needs an
  answer (what was merged, what was already there, an undo) in the same transaction; with
  events, ordering and failures become hard to see and to test.
- **Hard dependencies only** (the meal plan requires the shopping list). Simplest, but a
  family could not have one without the other.
- **One Dart package per module.** The compiler would enforce the boundary. It changes every
  import, the l10n setup, the goldens and the CI change detector at once; reconsidered when
  the allow-list is empty.
- **The calendar as a switchable module.** Trips, the timetable, rituals and the wall lean on
  it; a wall without a calendar would need a design of its own.
- **Leave it.** One `if` per feature and audience, as for the two kid switches. That does not
  scale past a handful.

## Consequences

- A calmer app for families that want less, and a place for features that are not for
  everyone.
- A new feature has a checklist (the manifest) instead of edits in eight shell files.
- Cost before any family sees a difference: the shells are taken apart first (#342, #343).
- Switches multiply the states. Tested are: everything on, each module off alone, and each
  declared `uses` pair with the used module off.
- Today and the wall are good because they mix features. Capabilities carry order hints and
  the shells keep the last word on layout.
- Every write function of a module gains one check; the family guide says "if … is switched
  on" where it describes a module.
