# 09 — Clients & User Experience (B2)

Implements NFR-1 – NFR-5, NFR-13, NFR-14 and FR-5.4. How people and devices get into
the app (sign-up, invitations, pairing, the getting-started card) is
[20 — Onboarding](20-onboarding.md).

## One application, three registers

There is one Flutter app — native on iOS, iPadOS and Android, plus a web build for the
laptop ([ADR-010](adr/ADR-010-flutter-and-self-hosted-supabase.md)). It presents itself in three registers, chosen by the **device's**
configuration (`device.ui_register`), not by screen width. A child's iPad and a parent's
laptop can be the same physical size and still need different interfaces.

| Register | Devices | Character |
|---|---|---|
| **adult** | Laptop browser (web build), parents' iPhones | Dense. Full navigation and all administrative screens; a navigation rail at 840 logical pixels and wider (built #129; [16, step 10.11](16-setup-plan.md#step-10--journey-gaps-before-launch-m15)). This is where planning happens. Keyboard shortcuts and bulk editing are M3. |
| **kid** | Children's iPads | Large. Icons before words, four or five destinations maximum, no destructive actions, generous animation and feedback. |
| **kiosk** | Family tablet between visits, including a previously paired wall display | Glanceable **Today** summary or **Calendar** week board. Choose a name to visit, and return to the selected display after 60 seconds idle. |

Responsive layout still applies within each register — the adult register must work on a
phone. On the family display the register also follows the person visiting.

**The bottom bar** (*added 2026-11-01*): on a phone (narrower than 600 dp) the home's
navigation bar is lower than Material's 80 dp: 64 dp in the adult register, 72 dp in the
kid register (its icon and label are larger). Material's height leaves a band of empty
surface under the labels, and a phone adds its own gesture inset below that; a destination
centres its icon and label, so nothing is lost, and each destination stays taller than its
touch target (specs/17). Wider screens keep the 80 dp bar. (`navBarHeight`)

Before a device belongs to a household it shows the **front door**
([20](20-onboarding.md#the-front-door)), the same on every device: continue with Apple,
Google or email, or connect a shared tablet. The pairing choice on the parent's phone
gives the child tablet or the family display, which can also be mounted on the wall.

## Screens by register

**adult**
- Today (agenda + tasks + tonight's meal + list count)
- Calendar: day / 3-day / week, a read-only month, presence bands, the rota month-grid editor
- Stundenplan: the grid per child, exceptions, terms, bell times, holidays
- Tasks: my tasks, family board, definitions admin, approvals
- Meals: week grid, recipes
- Shopping: list, catalogue, stores. The list is the tab (**Plan**); **Einkaufen gehen** opens the
  shopping trip, a full-screen route (`/shopping/trip`) outside the home shell, so the app bar
  and the bottom navigation are hidden until the trip is left (Planen, the system back, or the
  end of the trip). It is the one place the home navigation is hidden on purpose, so the thumb
  has the store to itself; the children's register has the same page
  ([07](07-module-meals-shopping.md#two-modes-2026-10-31-reworked-the-same-day)).
- Trips (*added 2026-11-15*, [30](30-trips.md)): not a tab. *Reisen* opens from the Calendar
  tab and from the trip card on Today: the list of ideas and trips, a trip with its plan,
  packing list and to-dos, the comparison of options with combinations, the time windows and
  discovery. Adults only; the kid register and the wall see the calendar entry and the
  countdown.
- Search (*added 2026-11-28*, FR-10, [below](#search)): not a tab. A magnifier in the home
  bar beside the gear opens it; the Calendar tab has its own entry, which starts with the
  appointments. Adults only.
- Settings: account and sign-in methods; members (edit, order, invite) and invitations;
  devices (connect, rename, revoke); the family (name, timezone, export, delete); household
  settings, presence baselines, feed tokens, subscribed calendars, reminders, getting
  started. Rewards live under Tasks, school and subjects under Stundenplan. The member,
  family and device editing is [16, step 10.1–10.2](16-setup-plan.md#step-10--journey-gaps-before-launch-m15);
  MCP/AI assistants are on hold ([retained work](deferred/mcp-and-ai-assistants.md)); the audit log is a later candidate.
  Settings is a short page of **groups**, each opening its own page (*regrouped 2026-10-24*,
  [21](21-household-settings.md#where-the-settings-live)): Personal, Family (family profile,
  region, members, usual week), Tasks and rewards, Calendar and school (with the connections),
  Meals, Rituals, Celebrations and seasons, Kitchen wall, Devices (this device, all devices),
  Account and security, Server, Help and about, and "Sign out this device" at the bottom.
  Settings open in a **Basic** view (*added 2026-10-19*): every group with something a family
  decides once, account deletion on a personal phone (easy to find, App Store guideline
  5.1.1(v)), and of the catalogue settings only region, streak jokers, reward approval, members
  editing their own events, the warm meal, night hours, completion sound, morning summary and
  event reminder (and Wusel, the table question, meal wishes and the week review). A group with
  nothing to show in the current view has no tile. **Advanced** shows everything else: feed
  tokens, subscribed calendars, the server, export, sign-in, security, leaving and deleting the
  family, and every other setting, including any a newer catalogue adds.
  The choice is per device and purely visual: a hidden setting keeps its value and applies.
- On a laptop the reading pages (Today, Stundenplan, Tasks, Shopping, the settings pages,
  the school setup, Neuer Termin and the event editor, recipes) are at most **960 px
  wide**, centred (`ContentWidth` in `core/ui`), so a title and its "in 3 Tagen" stay
  together; the calendar and the meal week, grids that use the width, take all of it.

**Settings on a shared device** (device classes of [08](08-users-auth-permissions.md)).
The family display shows the Settings gear on the wall and on the family tablet.
When nobody is acting it asks **Who are you?** and lets someone pick from the active
profiles. The children's tablet shows the gear once someone has chosen their name.

On a tap-to-switch device an adult enters their own six-digit PIN immediately, even if
they were already acting. Wrong attempts and Cancel leave Settings closed. Direct links
from outside Settings lead home until the adult has verified. A verified guardian can
open the controls that their device supports. A verified adult member opens their own
page, which children can open directly.

A member's own page is the Personal group narrowed to the settings members may change
for themselves (member scope, `self_service`), currently Wusel, Wusel's outfit and the
completion sound. It shows their name below "Settings". `/settings` and
`/settings/personal` show it. Other Settings links send that member to their own page.

The visit ends when the adult leaves Settings, switches profile, reaches the PIN
expiry, or the wall reverts to nobody. The router checks both direct links and pushed
routes. When the wall's Settings page is open, touches there count towards its idle return.

**kid**
- My day (my tasks + today's meal + my events + today's school in one card)
- Mein Stundenplan (the week's grid, today's lessons as large cards)
- My points (balance, reward shop, badges, streaks)
- Shopping (add + tick — children are surprisingly good at this; no list editing,
  no new list, no history). Only where a guardian switched it on (`household.kid_shopping`;
  decided 2026-11-04): a new family's children have the other four tabs, so the bar and the
  day stay about them. One switch for the family, not per child or by age: on a shared tablet
  every child has the same tab bar, Shopping opens before anyone is picked, and a birthday is
  optional. Every family that existed then keeps the tab. Since 2026-11-28 the switch covers
  every place a child meets the list, the wall included (below, "What a child sees").
- Family (who is doing what today)

These tabs are what a child of twelve or older has. A younger child has the simple view.

**The simple view** (*decided 2026-11-28*, issue #298). Choosing a child changed almost
nothing on the wall and on the tablet for everyone, and the kid register's five tabs are more
than a young child needs. A child **under twelve** therefore gets one page, on every device:

- **Who:** a member of kind `child` whose birthday makes them younger than twelve, and a child
  without a birthday, which is optional (`Member.isYoungChildOn`). A family that never entered
  one gets the simple view and leaves it by entering the birthday. There is no switch per
  child: the age is the rule.
- **Where:** everywhere the child is the acting person. The kid register shows it in place of
  the tabs; the tablet for everyone and the wall turn into the kid register for as long as the
  child is chosen (`uiRegisterProvider` is the register on screen, `deviceRegisterProvider`
  the device's own). On the wall a tap on the child's name on the week board chooses them,
  and so does their avatar in a detail (the chore board, the shopping list), which then
  closes; *Zurück* in the band and the 60 s idle return bring the display back.
- **What:** Wusel's greeting with the points (a tap opens the points page), the day buttons,
  and the chosen day: on today the child's chores, then school as one card (a tap shows that
  day's lessons), what to pack, the appointments the child attends, the warm meal, and on
  today the meal wish; the Tischfrage and the Wochenrückblick appear at their time. No tab
  bar, no Family page, no week timetable, no countdown list. What a card opens (lessons,
  points, shopping) opens inside the page with one *Zurück*, not as a route, so the wall's
  idle timer and the avatar bar stay with it.
- **Only their own:** every appointment shown is one the child attends. Nothing of a sibling
  or a parent appears.

**What a child sees** (*decided 2026-11-28*). Three limits hold for every child, whatever the
age and the device (`features/kid/application/child_view.dart`):

- **Today and the next three days.** The simple view has four day buttons (*Heute*, *Morgen*,
  two weekdays) and no way to another day. A child of twelve or older in the adult register
  has a Calendar tab of the same four days with only their own appointments, without the
  week and month views (`CalendarMode.nextDays`). The kid register's *Mein Tag* shows today.
- **Today is what is still to come** (issue #319). On today's page, in the simple view and
  on *Mein Tag*, an appointment leaves the list one hour after it ended
  (`kidEventsFor(minutesNow:)`; an all-day one stays the day). From noon, once none of
  today's is running or still to come, tomorrow's follow under *Meine Termine morgen*
  (`kidLooksToTomorrow`), only where `household.kid_calendar` is on. On another day nothing
  says "heute": a meal reads "Abendessen: …", planned or not.
- **A child's own birthday is theirs.** Where a child reads a birthday countdown (the kid
  register's *Worauf ich mich freue*, Wusel's line, the countdown on a child's adult Today)
  their own says "Du wirst 8" or "Dein Geburtstag", and on the day "DU hast Geburtstag!",
  never their name as if it were a sibling's (`countdownTitle(viewer:)`). The wall and the
  family's shared pages keep the name.
- **Two switches for guardians**, `household.kid_shopping` and `household.kid_calendar`
  ([21](21-household-settings.md#household-and-members)). Shopping off: no Shopping tab or card
  for a child. Calendar off: a child sees only today (no day buttons, no Calendar tab).
- **The family display between visits** shows the appointments marked for the wall. The
  shopping list respects the children's shopping switch until an adult taps their name.
  A child who selects their name gets the existing limits in their own calendar.

Attribution on a shared device is cooperative ([08](08-users-auth-permissions.md)), so these
limits decide what the app offers, not what the server allows: a child who taps a parent's
name sees the parent's view. What needs a guardian still asks for the PIN.

| Who is at the device | Kids' tablet | Tablet for everyone | Wall |
|---|---|---|---|
| nobody | the picker (Shopping and Family open, as before) | the chosen Today or Calendar display | the same Today or Calendar display |
| a child under twelve | simple view | simple view, back to the display after 60 s | same |
| a child of twelve or older | the kid tabs | adult tabs without the switched-off ones, own four days in the calendar | the week board, as for an adult |
| an adult | the kid tabs, as before | adult tabs | the display and the original wall actions |

How the kid register fits its screen (decided 2026-10-26, after layout checks on phones,
tablets and the web from 320 to 1920 px):
- **Phones stay upright.** Held sideways, the tabs left too little height
  for the page, so on a phone (shortest side under 600 dp) the kid home is portrait only;
  tablets turn freely.
- **Pages are at most 840 px wide**, centred, so a tick stays near its chore's title.
- **The bottom bars** keep their labels on one line (the font shrinks until the longest
  fits, never below 11 px), cap the text scale at 1.3, and the avatars are one centred
  row that scrolls sideways for a large family. With nobody picked, *Mein Tag* shows only
  the big picker, not the bar as well.
- ***Mein Tag* keeps its order** (greeting, new badge, Tischfrage, chores), but the badge
  and the Tischfrage are slim lines (the Tischfrage opens on a tap), so the chores stay in
  view. On a phone Wusel and the points share a row above a full-width speech bubble.
- An **undo message** after a tick goes by itself and when the child switches tab or
  person, so nobody undoes someone else's chore.

Fewer elements (decided 2026-11-03): each thing is said once, and an empty state is
left out rather than shown as a card.
- *Mein Tag*: a new badge is Wusel's line in the greeting (the slim badge line only
  without a lively Wusel); today's school is one card (first to last lesson, the lesson
  now, the number of changes) that opens *Mein Stundenplan*, where the lessons are;
  tomorrow's equipment stays. A done chore shows its green tick, not the word as well;
  the meal card does not add "you eat too"; a child without a timetable has no school
  section, and a day without appointments has no appointments section.
- *Mein Stundenplan* and *Familie* have no page title (the tab and its band say it);
  the day chips show the weekday, the date is spoken only. On *Familie* a member's row
  leaves out "nothing planned" and "no chores open".

**kiosk**
- **Today** shows today’s appointments marked for the wall, who is where, and the meal.
  **Calendar** shows the week board, seven days at once, with the existing tap-through details.
  The header menu changes the view, and the device remembers the selection locally. A family tablet starts with Today and a previously
  paired wall starts with Calendar.
- The profile dock opens a visit. Leaving, or 60 seconds without input, returns to the display,
  clears the acting profile and ends any guardian verification window.

### Who is here

On a shared device and on the wall the question "who is acting" floats over the page
instead of taking a band from it (2026-11-28, issue #306; before, a row of avatars in its
own colour cut the page with a hard line):

- **Nobody chosen:** a dock at the bottom centre, as wide as the family, with the
  question and one avatar per active member (circle, initial, name). It has no outline:
  its edge fades into the page and a soft shadow lifts it
  ([17](17-design-system.md#who-is-here)). A large family scrolls sideways inside it.
- **Someone chosen:** the dock sinks away and a button at the bottom end shows who is
  acting (avatar, name, a door), at least 48 dp high. A tap gives the device back to
  nobody; the kiosk also does that after 60 s without a touch.
- **The page under it** is told the room the bar covers as bottom padding, like a gesture
  bar's, so its last entry scrolls clear; a page's own floating buttons sit above the bar.
  A tap beside the dock or the button reaches the page.
- The kid home's big picker is the one place to say who is here while it is shown: no
  dock under it.
- Where motion is off, the dock and the button swap without moving (specs/26 "Motion").

## Search

*Built 2026-11-28 (issue #299), FR-10.* One page (`/search`, `features/search`), one field
that has the focus when the page opens, and under it what answers, grouped by kind in the
order of the home's tabs: appointments (then past appointments), chores and rewards, recipes
(title and tags), open items of the shopping lists, settings.

- **Two sources.** Chores, rewards, recipes, shopping items and settings are what the app
  already holds; they are searched on the device as each letter is typed and work without
  network. Appointments are asked of the server ([05](05-module-calendar.md#finding-an-appointment)),
  350 ms after the last keystroke; their section holds its place with a progress line while
  the answer is under way, so only its rows move what is below.
- **One rule** for all of it (`core/text/search.dart`): the folding of the shopping search,
  every word has to be found, a title match first. The same field widget everywhere
  (`core/ui/search_field.dart`): a magnifier, a hint that says what is searched, a button
  that empties it.
- **Five rows a section**, then *Alle n zeigen*: five kinds share one screen. From the
  calendar (`/search?scope=events`) the page shows appointments only, all of them.
- **A result leads to its thing**: an appointment to its day in the calendar, a chore or
  reward to its editor, a recipe to the recipe, a shopping item to its list in the Shopping
  tab, a setting to its group's page with the row in view
  ([21](21-household-settings.md#finding-a-setting)). Settings are among the answers only for
  someone who may open all of Einstellungen.
- **Where it opens.** The magnifier stands beside the gear on every adult home tab but the
  calendar's. That bar is full (a 48 px button there pushes the date or "Heute" out, and the
  module picture of [26](26-colour-and-ambience.md) keeps its place), so the calendar's
  toolbar has the entry itself: a button after the four view buttons where the bar shows
  them, the last entry of the view menu elsewhere.
- **Not** on the wall (FR-8.12) and not in the kid register.
- **List filters** (FR-10.4): the chores and the rewards under Tasks get the same field above
  the list from seven entries on (`listFilterFrom`, the wish picker's rule for recipes); below
  that the eye is quicker than the keyboard. The recipes page, which had its own field, uses
  the shared one.

Not built: past meals and shopping history ("when did we last buy it?"), which would ride on
the same function, and a filter for the family's own table questions.

## Gestures

A swipe left or right steps through whatever a screen already pages with buttons
(added 2026-10-25). Children swipe before they read, and on a phone the chevrons are a
small target in a full app bar. One shared widget (`core/ui/swipe_stepper.dart`) does it
everywhere, so the rules are the same on every screen:

| Screen | A swipe towards the reading direction's end | The way without one |
|---|---|---|
| Calendar: day, 3 days, week, month | The next day, days, week or month | Previous / next in the toolbar |
| Meals | The next week | Previous / next week |
| Stundenplan (adult) | The next week | The arrows beside Monday and Friday |
| Mein Stundenplan (kid) | The next school day, Monday to Friday | The day tabs |
| Simple view (child under twelve): the day page and a day's lessons | The next of the child's days; on the lessons, back from the first day closes them | The day buttons, *Zurück* |
| Simple view: the points | Towards the start only: back to the day page | *Zurück* |
| Week board (kiosk) | Next week; back is this week, never further | Header menu, also available with a mouse or keyboard |
| Dienstplan picker in the event editor | The next month | Previous / next month |
| Shopping list item (adult only) | Takes it off, with **Rückgängig** for 5 s | Item sheet (long press, or a tap in Plan) → **Entfernen** |

- **A swipe is only a shortcut.** Every step it makes has a visible control, and that
  control stays. VoiceOver and TalkBack keep swipes for themselves, so the buttons (and,
  for a shopping item, a custom accessibility action) are the way there; the swipe
  stays out of the semantics tree.
- **Touch and stylus only.** A mouse drag on the web still selects text and drags a
  meal. There, ← and → step instead, while no control has the keyboard focus, no dialog
  or pushed page is over the screen, and no text field is focused. The Dienstplan picker
  leaves the arrow keys to the editor's fields.
- **One threshold**: a quarter of the width, or a flick of 300 px/s. A swipe that starts
  in the system's gesture area at the screen's edge (Android's back gesture) is left to
  the system.
- **The content follows the finger** and the next one slides in after it; at an end of
  the sequence it resists and a light haptic tick says so. Under reduced motion (specs/26
  "Motion") nothing slides: the step comes at once.
- **Not swiped**: the home destinations (a swipe would collide with every screen's own),
  approvals (each passes the PIN gate, and a decline must not happen by accident), and
  the shopping lists (the rows already swipe). The week review keeps its own story
  gestures (specs/27).
- **Destructive swipes are adult-only.** The kid register has no destructive action and
  the wall none at all, so a shopping item cannot be swiped away there.
- The kiosk's look ahead fills only the day columns with next week; the header (clock,
  "als Nächstes") and the footer stay with today, and only the columns follow the finger.
  It is not a mutation, and the 60 s idle revert brings the board back to this week.

## The week board

*Added 2026-08-30 (FR-8.1 – FR-8.11). This replaces the earlier "today dashboard" as the
kiosk's standard screen.*

**Mockup:** [`specs/mockups/kiosk-week-board.html`](mockups/kiosk-week-board.html) —
interactive, German, with a Tag/Nacht toggle and working tap-through; published at
https://claude.ai/code/artifact/748ae563-53fa-4645-8c9a-302d42011e76. Built to be argued with before anything is coded: it carries the
five decisions the family has to make (Q23, Q25–Q27 in [14](14-open-questions.md)) as
questions on the page.

The kitchen screen answers a different question from a phone. A phone is asked "what is
next?"; the kitchen is asked **"what does this week look like?"** — usually by someone
standing with a coffee on Sunday evening or a school bag on Tuesday morning. So the
standard view is seven days wide, and today is merely the loudest column, not the only
one.

### The rule that makes it readable

**Every day column contains the same zones, in the same order, at the same height.** The
eye learns the geometry once and then reads by position rather than by searching. A column
that reflows because Wednesday happens to be busy destroys that, so zones keep their band
even when empty — a day without a meal says "nothing planned", which is itself information.
The one exception is a week without a single planned meal (issue #406): seven times
"nothing planned" tells a family that does not plan its meals nothing, so the meal zone is
left out for that week and the appointments take its room. Every column still has the same
zones.

The board below shows the reference household
([21](21-household-settings.md#the-reference-household)): two children, two adults. Another
household gets one row per member, and the time boundaries, rollover and night hours are
household settings with these values as defaults.

```
┌────────────────────────────────────────────────────────────────────────────────────┐
│ Mittwoch, 2. September · 17:42     KW 36     ● Als Nächstes: 18:30 Chili sin Carne  │
├──────────┬─────────┬─────────╥─────────╥─────────┬─────────┬────────┬──────────────┤
│  KW 36   │ Mo 31.8.│ Di 1.9. ║ Mi 2.9. ║ Do 3.9. │ Fr 4.9. │ Sa 5.9.│ So 6.9.      │
│          │         │         ║  HEUTE  ║         │         │        │              │
├──────────┴─────────┴─────────╨─────────╨─────────┴─────────┴────────┴──────────────┤
│░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░│
├──────────┼─────────┼─────────╥─────────╥─────────┬─────────┬────────┬──────────────┤
│ ● Emma   │ 8–14:25 │ 8–14:25 ║ 8–14:25 ║ 8–14:25 │ 8–13:35 │  frei  │  frei        │
│    9     │         │ FreiDay ║ Sport   ║ Sport   │ Sport   │        │              │
│ ● Paul   │ 8–11:30 │ 8–12:45 ║ 8–11:30 ║ 8–12:45 │ 8–11:30 │  frei  │  frei        │
│    7     │Hort 15  │Hort 15  ║Schwimmen║Hort 15  │         │        │              │
│ ● Julia  │ DIENST  │·zu Hause║ DIENST  ║·zu Hause│·zu Hause│·zu Haus│·zu Hause     │
│          │8:30–14  │         ║8:30–14  ║         │         │        │              │
│ ● Thomas │·Homeoff.│BÜRO HH  ║·Homeoff.║◀── Dienstreise Berlin ──▶│·Homeoff.│      │
├──────────┼─────────┼─────────╨─────────╨─────────┼─────────┼────────┼──────────────┤
│░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░│
├──────────┼─────────┼─────────╥─────────╥─────────┼─────────┼────────┼──────────────┤
│ Vormittag│10:00    │         ║         ║         │         │10:00   │11:00         │
│          │Heizung ●│         ║         ║         │         │Turnier●●│Oma+Opa ●●●● │
│ Nachmit. │15:00    │14:30    ║16:00    ║15:30    │         │16:00   │              │
│          │Turnen  ●│Zahnarzt●║Turnen  ●║Klavier ●│         │Grillen?│              │
│ Abend    │         │         ║19:30    ║         │18:00    │        │              │
│          │         │         ║Elternab●║         │Kino  ●●●│        │              │
├──────────┼─────────┼─────────╨─────────╨─────────┼─────────┼────────┼──────────────┤
│░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░│
├──────────┼─────────┼─────────╥─────────╥─────────┼─────────┼────────┼──────────────┤
│ Warmes   │ABEND    │ABEND    ║ABEND    ║ABEND    │ABEND    │MITTAG  │MITTAG        │
│ Essen    │Kürbis-  │Nudel-   ║Chili    ║Fisch-   │Flamm-   │Pesto   │Braten        │
│          │suppe    │auflauf  ║sin Carne║stäbchen │kuchen   │        │              │
│          │●●●● Jul │●●●● Tho ║●●●● Jul ║●●●○ Jul │●●●○ Jul │●○○● Tho│●●●● +2 Gäste │
├──────────┴─────────┴─────────╨─────────╨─────────┴─────────┴────────┴──────────────┤
│ Heute offen: Emma 2 · Paul 1 · Julia 1    Einkaufsliste 7                          │
└────────────────────────────────────────────────────────────────────────────────────┘
```

### The zones

| Zone | Height | Contents | Source |
|---|---|---|---|
| **Header** | 1 line | Full date, clock, calendar week, the next-up line; the freshness marker only once the board is out of date | — |
| **Wer ist wo** | One row per member, always in the household's member order (`profile.sort_order`) | Children: the school-day span from the Stundenplan, plus the lessons worth knowing about the evening before (Sport, Schwimmen, FreiDay) and the Hort end time — never the individual subjects. Adults: the **deviation** from their baseline, as a filled band; the baseline itself stays a quiet muted chip, and under either a "Termine bis 17:00" line (FR-1.19) saying when that person is out of meetings. Bands span multiple columns where they span multiple days. | [15](15-module-school-timetable.md) |
| **Termine** | 3 fixed bands — Vormittag (< 12:00), Nachmittag (12–17), Abend (≥ 17:00) — 2 slots each, then "+n weitere" | Key appointments only (`importance='key'`), time above title, and a **dot per attendee** in their member colour at the right edge; four dots means the whole family. Day parts rather than a time axis: a wall display is read for "which afternoon is full", not for "what happens at 14:15". | [05](05-module-calendar.md) |
| **Warmes Essen** | 1 row | One warm meal a day — Mittag at the weekend, Abend on school days, with the slot named in the cell; a household that eats warm twice gets lunch above dinner in the cell, one that does not an empty cell (`meals.warm_meal.*`, specs/21). Under it, one dot per member, filled when they are eating, hollow when not, plus who is cooking (as a name, not an icon) and a guest count. | [07](07-module-meals-shopping.md) |
| **Footer** | 1 line, or none | Open tasks per member, shopping-list count, countdowns, Sunday's look-back, night-mode indicator. Without anything to show it is not drawn (see below). | [06](06-module-tasks.md) |

**An empty footer is left out** *(2026-12-01)*. The footer's entries come from the modules
(the open chores, Sunday's look-back, the countdowns, the shopping count; ADR-024). When none
of them has anything to show (their modules are off, or an entry has nothing, such as the
countdowns without a countdown), the wall draws no footer bar and the zones above take its
height. At night the bar stays, because the night-mode indicator lives there. With any entry
present the layout is the one above, unchanged.

**Why the zones carry no titles.** Narrow sunken bands separate the zones; the gutter
names every row — a member, a day part, "Warmes Essen" — so a title band over each zone
said nothing new, and its legend ("blass = Grundzustand", "Punkte = wer betroffen ist")
is learned once and then only costs height. *(Changed 2026-10-15: the three caption bands
with their legends took the room the zones needed for their two-line layouts at
1280×800. The legends live in the user documentation.)*

**Why the dot row matters.** "Wer isst mit?" is the single most-asked question in a
family's afternoon, and it is answerable from the presence and school data the system
already holds: `travel` or `away` over the meal slot means not eating; Hort past the care cutoff
(`meals.care_lunch_cutoff`, default 14:00) means the child is out for lunch. The dots are therefore mostly correct without anyone touching
them, and tapping the zone corrects a day in two taps. A multi-select that must be filled
in by hand would be empty by week three.

**Why only the deviation is loud.** In the reference household David works from home most
days and Sarah is at home on the days she is not on Dienst; drawing that as a filled band
per member per day would make the
zone one solid block of colour in which the Tuesday office day and the two-day Dienstreise
disappear. So each member carries a **baseline** (`profile.default_presence`), rendered as
a muted chip, and only what departs from it gets a band. This also halves what has to be
entered: "Mo + Mi Dienst" is one series, and nothing at all is entered for a normal day.

**Why the school zone stays short.** Seven Stunden per child is a grey rectangle at
two metres. The wall carries the span plus what has to be packed the evening before; the
full grid is one tap away and lives on the children's iPads.

### Today, and the rest of the week

- Today's column is wider, brighter and bordered; the other six are legible but recede.
- A **"jetzt / als Nächstes"** line under the header names the next thing to happen today
  with a countdown ("in 25 Min: Zahnarzt, Mia"). Once the board has rolled over to the week
  that starts tomorrow, it names tomorrow's first appointment, and with none the line and
  its pill are absent: never a pill with only its dot. This is the one piece of urgency the
  board carries; everything else is context. The next thing is shown whole; the one after
  it ("danach …") follows only when it fits beside it, never as two halves that both end
  in an ellipsis.
- Past days this week are dimmed rather than removed. Monday still explains why the
  laundry basket is full.
- The week rolls over at a configurable point at the weekend (`board.rollover`, default
  Saturday 12:00, Q26) so that Sunday evening's planning session is looking at the week it is planning.

### Considered and rejected: merging the zones

The obvious criticism of the layout above is that it splits one thought in two. David is
in the Homeoffice row and the Heizungswartung is in the Vormittag band, three centimetres
apart, and the reader has to join them — even though the appointment is only possible
*because* of the presence.

Two merged layouts were built and compared on screen ([mockup](mockups/kiosk-week-board.html)):

- **Person rows own their appointments.** One zone; each row carries a person's state and
  their appointments together, plus an "Alle" row for whole-family items. Reads beautifully
  per person; loses the sweep across the family that answers "which afternoon is full".
- **Person × day part.** Each day column split into three narrow strips, the presence drawn
  as a bar across the strips it covers and appointments sitting on it. Answers both
  questions and shows the Homeoffice/Heizung relationship literally — but at seven days the
  strips are too narrow for a title at 24 px.

**Decided 2026-09-02: keep them separate.** The week board is read first for "which
afternoon is full" and only then for "what is one person's day", and the split layout is
the only one of the three that keeps full-width titles at kiosk type sizes. The joining
work the reader has to do is real but small, and the `busy_until` line ("Termine bis
17:00") does most of it: it says in the presence zone what the appointments in fact imply.
A third rejected option — folding presence into the three day-part bands — would print
"Homeoffice" three times a day and still not answer "where is Jack".

### Degradation rules

The board must never scroll and never break its geometry. In order:

1. Truncate long titles with an ellipsis; the tap-through has the full text. Before
   that, a line says less: a lone appointment's title takes the lines its cell holds (in
   a two-line cell beside its time, "10:00 Heizung wird / gewartet"), a birthday under
   the date drops the age ("🎂 Emma"), a school's own day off too long for the column
   says "schulfrei", and the footer's countdowns shorten ("🎂 Emma · in 3 Tagen") before
   one of them goes.
2. Beyond three appointments in a day, show two and "+2 weitere".
3. Beyond two presence bands for one person in a day, show the longest and a "+1".
4. On a narrow screen, the weekend collapses into one half-width column.
5. Never drop a zone. An empty zone is a statement; a missing zone is a bug.

**Accessibility decision, 2026-10-17 (A6/A7, `t_da411148`).** The 24 logical-pixel
minimum applies to all kiosk text, including initials, captions, counts and band
labels, after any fitting or transforms. Truncate at that minimum; do not shrink
text below it. Full labels remain available in the existing tap-through detail and
semantic names. Keep overflow counts readable and preserve each zone's purpose.

Respect system text scaling, including 200%, in all registers. Do not clamp or
replace the kiosk's text scaler to make the board fit. At larger text sizes, show
fewer summaries using the degradation rules above, while keeping the seven-day
geometry, all zones, readable overflow indicators and access to full detail. The
reference acceptance viewport is 1280×800 logical pixels in landscape, with the
reference household, in each application language (DE/EN/FR/ES). No RenderFlex overflow, overlapping
text or clipped controls is acceptable at 100%, 150% or 200%. This does not claim
that every appointment title fits in full on the board. Other panels draw the board on a
canvas at least 1280×800 that grows along the panel's long side (1422×800 on 16:9) and
scale it to fit, so every aspect ratio has the reference rows and a wider one only wider
columns; the header keeps its height through the day, the Tischfrage included.

Past days and the night variant may recede through backgrounds, borders and visual
emphasis, not by making their information unreadable. Do not apply a fixed opacity
to an entire content subtree. Keep rendered text at **at least 4.5:1** against its
actual composited background in light, dark and night, including past days and
multi-day bands. This retains specs/17's existing stricter text-token rule rather
than relaxing large kiosk text to the WCAG AA 3:1 allowance. Night lowers glare,
not the acceptance threshold.

The tap-through details are where the full labels live, so they never truncate: at
every text scale their text wraps, their columns grow with it and nothing ends in an
ellipsis or a line limit. On the family task board only members with chores today get
a column; those with nothing left share one line under them, so the open chores are on
screen without a scroll. Columns that do not fit side by side take a second row rather
than a sideways scroll, and a detail that
goes on below its edge fades out there, so it never seems to end where it does not. A
detail is drawn on the board's 1280-wide canvas, so a larger panel scales it as it scales
the board. Past days, finished appointments and cancelled lessons in a
detail recede through their ground (`sunken`), with the same 4.5:1 rule (`t_10f0b348`).

### Touch behaviour

Tapping is a shortcut into detail, never into editing — the wall display is the wrong
place to type, and a mis-tap while cooking must not be able to change data.

| Tap | Opens | Reverts |
|---|---|---|
| A day column | That day in full: every appointment, every child's lessons, every meal | 60 s |
| A child's row | That child's **Stundenplan for the week** — the paper timetable's own shape: numbered Stunden down the left with their bell times, weekdays across the top, today's column marked, Entfall struck through, Vertretung labelled, and a "morgen einpacken" line at the bottom (subjects' equipment plus the one-off things noted for that day, FR-7.15, with chips to add and remove while someone is acting) | 60 s |
| An adult's row | That person's week: baseline, deviations, their appointments and what they are cooking | 60 s |
| The meal zone | The week's meal plan; two taps to correct who is eating | 60 s |
| A day's school cell (the `8:00–14:25`) | **That child's school day**: every Stunde with its bell times, subject and room, the long breaks between them, what is already over, plus Vertretung and Entfall in place — and the full week grid underneath with that day's column raised | 60 s |
| The footer's task count | The family task board, where a chore can be ticked as the tapped profile | 60 s |
| The footer's shopping count | The **tile picker** — recents, frequents and categories, no search field, writing to the default list (FR-8.12, [07](07-module-meals-shopping.md#on-the-wall)) | 60 s |
| Anywhere, after an avatar tap | The acting profile is set for that interaction only ([08](08-users-auth-permissions.md)) | 60 s |

Three mutations are reachable from the kiosk in v1, and only three: ticking a task,
correcting the "isst mit" dots, and adding something to the shopping list. Everything else
is read-only by design — the wall is where you find out what is true, not where you change
it.

### Freshness and failure

- Live via Supabase Realtime invalidations; a full refetch every 5 minutes as a belt-and-braces measure, because a
  wall display that has silently stopped updating is worse than one that is obviously
  offline.
- A live board says nothing about its freshness. When the connection is lost, or no
  refresh has succeeded for two refetch intervals, the header shows "zuletzt aktualisiert
  17:05", and a lost connection adds a muted banner. The last good board stays on screen
  (FR-8.10). *(Changed 2026-10-15: the permanent "aktualisiert vor 4 s" was dropped — on a
  board that is always current it was only noise, and it crowded the next-up line.)*
- **A restart without network** *(built 2026-11-10, #128)*: the app stores the last good
  answer of the reads a wall and a child's tablet need — the device's own record, the
  board week, members, settings, the day's chores and points, the timetable and the day's
  appointments — and uses it when the server cannot be reached (the read cache of
  [ADR-006](adr/ADR-006-offline-strategy.md)). The wall shows its stored week at once,
  before the server has answered, and marks it as above. The children's home and a phone
  show a strip "zuletzt aktualisiert 17:05" with the time of the oldest stored answer on
  screen; when that is not today the day is named too ("Sa 7.11., 17:05"), on the wall as
  well. A stored answer is keyed by its arguments, so one day's chores never stand in
  for another's: without one there is the usual error. Only a network failure falls back;
  what the server refuses is never papered over. The first good answer afterwards
  refetches everything on screen. Stored answers belong to one account and one family and
  are deleted on sign-out, on leaving the server, when the device is removed or when
  another account or family uses the device. Nothing can be changed offline except the
  shopping list ([07](07-module-meals-shopping.md#offline--the-one-place-it-is-non-negotiable)).
- Night variant from 21:00 (`device.night_hours`, per kiosk, default 21:00–06:00): dark ground, reduced contrast, meals and tomorrow's first
  appointment emphasised, everything else calmed down.

## Platforms and distribution

*Rewritten 2026-10-11: native apps replace the PWA. The constraints that shaped the old
section — no install prompt, push only from the home screen, no background sync, storage
eviction — no longer apply to the phones, iPads or wall tablet.*

| Device | Build | Arrives via |
|---|---|---|
| Parents' iPhones, children's iPads | Flutter iOS app | TestFlight ([ADR-011](adr/ADR-011-native-distribution-and-ci-cd.md)) |
| Wall tablet, any Android phone | Flutter Android app | Play internal testing track |
| Work laptop | Flutter web build | The household's own server, which serves the web build of its release ([10](10-deployment-and-ops.md)) |

### Native reality, current as of 2026

These still constrain the design:

| Constraint | Consequence for WuselWall |
|---|---|
| iOS gives apps **no reliable background execution**; background fetch is opportunistic and often skipped | A reminder is handed to the OS ahead of time as a local notification, planned from data the app already holds and replaced whenever it changes (Q47), or pushed by a server; never a timer inside the app. Whatever needs a server event to happen first (a reward request) is a notice on Today instead, until a relay exists. The shopping outbox drains when the app resumes or connectivity returns, so pending state is still shown honestly. |
| Notifications need **permission**, asked once; a refusal is hard to undo | Never at first launch: the system's prompt follows a tap on an explicit button, offered once in a sheet on arriving at home, on the getting-started card ([20](20-onboarding.md#the-getting-started-card)), where a reminder is chosen and in Einstellungen. After a refusal the same button opens the system settings ([Asking for notifications](#asking-for-notifications)). |
| Push would travel through **Apple (APNs)** and, on Android, **Google (FCM)**, with the project's credentials (ADR-018) | Not in v1 (Q47). If a relay is built: payloads carry as little as the notification needs, nothing that would not be fine on a lock screen; provider choice [Q38](14-open-questions.md). |
| **TestFlight builds expire** after 90 days | Release at least quarterly; the pipeline makes that a tag. |
| The **web build** is a Flutter canvas, not HTML: a larger first download, no browser find-in-page, weaker screen-reader support than native | Acceptable for one adult on a laptop. The web build is the adult register only; it is never the kiosk and never a child's device. |
| iOS **App Intents, widgets and Live Activities** are now possible, but need native Swift alongside Flutter | Not in v1. Shortcuts still covers Siri ([12](12-mcp-and-assistants.md)); a widget for the open-task count is a natural M3 candidate. |

The app badge (open-task count) is available natively on both platforms and replaces the
Badging API plan.

**Secrets on the device and on the web (2026-11-02, security review F24/F25).** On iOS the
session, the chosen server and the setup key are Keychain items of the class
`first_unlock_this_device`: they never travel in a backup to another phone, which signs in
again (`app/lib/core/storage/app_secure_storage.dart`). The web build loads only its own
scripts and CanvasKit from its own origin (a custom `web/flutter_bootstrap.js` pins
`canvasKitBaseUrl`, also in builds without `--no-web-resources-cdn`), and carries a
Content-Security-Policy as a meta element; the compose stack's web host sends the same policy
as a header with `frame-ancestors 'none'`, `Referrer-Policy: no-referrer` and a
`Permissions-Policy` that allows the camera only to the page itself. No route puts an email
address or a code in its location, so none lands in the browser's history.

## The wall display

> **Built 2026-10-15.** The wall shows appointments marked for the kitchen. Tapping a day shows its full appointment list. Existing wall devices keep
their original server permissions and can use either display mode from their current pairing.

The hardware is a decision worth making early because it constrains the UI.

| Option | Pros | Cons |
|---|---|---|
| **Cheap Android tablet running the WuselWall app pinned in kiosk mode** *(recommended)* | The native app, updated automatically from the Play internal track. Android's lock-task (screen pinning) keeps it in the foreground; the app keeps the screen on and dims for the night variant, and set as the tablet's home app it is what appears after a reboot. €120–180. | Scheduled screen-off and motion wake are no longer provided by a kiosk browser — the app does the dimming itself, and true screen-off needs device-owner provisioning or a smart plug. Another Android device to keep patched. |
| Android tablet + Fully Kiosk Browser showing the **web build** | Fully Kiosk's remote admin, motion wake and scheduling | The kiosk then runs the Flutter web build, which is heavier on a cheap tablet than the native app, and loses native push and offline. A fallback, not the plan. |
| Old iPad in Guided Access, running the iOS app | Free if you have one; excellent screen | Guided Access is a poor kiosk mode: no scheduled wake, awkward recovery after a reboot, and a TestFlight build that lapses after 90 days without a release. |

Whatever the hardware, the kiosk register needs: no scrollbars, no system chrome, a
realtime-driven refresh with a periodic fallback so it is never stale, a dark variant after 21:00, and
resilience to losing the network — a wall display showing an error screen is worse
than one showing yesterday's slightly stale plan.

**Landscape, and at least 1280×800.** The week board needs seven columns plus a row label
gutter; below roughly that width the weekend has to collapse (degradation rule 4) and the
board starts losing what makes it useful. Check the panel's actual resolution before
ordering, not the marketing diagonal — cheap 10" tablets in this price range are often
1280×800, which works, and occasionally 1024×600, which does not.

## Realtime and notifications

> **Built 2026-10-15.** Notifications are local only (Q47): on personal phones the app schedules a morning summary (default 07:00, the day's appointments and tasks, and the first appointment) and, if switched on, a reminder before each appointment. Settings are per person (Einstellungen → Benachrichtigungen; until 2026-12-12 Persönlich → Erinnerungen). *Since 2026-11-14* an appointment can carry a reminder of its own, saved with the event and planned on the phone of everyone it concerns in place of that person's lead time ([05](05-module-calendar.md#a-reminder-for-one-event)). Nothing is sent to a server or a third party. Shared devices and the wall have no reminders; a child's own phone has (the allowance, a birthday). *Since 2026-12-12* every personal phone is offered them once, a refused permission leads to the system settings, Android schedules exactly where it may, and a birthday reminds on its morning ([Asking for notifications](#asking-for-notifications), Einstellungen → Benachrichtigungen).

- **Supabase Realtime** delivers live updates while the app is open: database triggers
  broadcast small invalidation messages (`board:changed`, `shopping:changed`) on a
  private per-household channel, and the client refetches. On reconnect, refetch rather
  than replaying missed messages.
- **What must reach a closed app**, and how v1 does it without push (Q47):
  - morning summary of today's tasks and events (per member, configurable time) — a local
    notification;
  - an event starting in N minutes — a local notification;
  - a reward redemption awaiting guardian approval — a notice on Today, the count on the
    Tasks tab and in the next morning summary ([16, step 10.5](16-setup-plan.md#step-10--journey-gaps-before-launch-m15));
  - a task verified and points credited — seen in the kid views the next time they open;
  - another adult starts a shopping trip (2026-11-14, issue #242) — a notice on Today, and
    while the app is running a banner (app in front) or a local notification (app out of
    sight, personal phone) the moment it arrives; a closed app is not reached and shows the
    notice when it is opened during the trip ([07, "Telling the others"](07-module-meals-shopping.md#telling-the-others-added-2026-11-14-issue-242)).

  A native push (APNs, FCM, through a relay the project would run) comes only if families
  miss these in practice.
- Each member controls their own notification set. Default to few: the fastest way to
  train a family to ignore an app is to notify them about everything in week one. The
  defaults — morning summary at 07:00 on, everything else off — are in
  [21](21-household-settings.md#notifications).
- **Local reminders** (built 2026-10-14, [14 Q47](14-open-questions.md)): Android and iOS schedule the morning summary and the event reminders on the phone itself, for the acting member on a personal device only, never on shared or kiosk devices. They are planned seven days ahead from data the app already has and replaced whenever it changes. Nothing leaves the device, and the system prompt appears only after a tap (see [Asking for notifications](#asking-for-notifications)).
- The web build gets realtime but no push; the laptop has Outlook for that.

### Asking for notifications

*Added 2026-12-12 (issue #390).* A reminder that the system may not show is lost without a
word, so the app makes sure a person knows where their phone stands and reaches the switch
in one tap. Until this the prompt hung on one row of the getting-started card, which only a
guardian sees and many dismiss; whoever joined later was never asked.

- **Three states**, read from the system each time the app comes to the front: *allowed*;
  *not asked yet* (one tap brings the system's prompt); *refused* (the system said no, or
  the person switched notifications off there). Neither Android nor iOS asks a second time
  by itself, so after a no the same button opens the app's notification page in the system
  settings, and the app names the path in that system's own words (Android: Settings ›
  Apps › WuselWall › Notifications; iOS: Settings › Notifications › WuselWall › Allow
  Notifications). The phone remembers the no; neither system reports it.
- **The prompt still comes only after a tap**, never at launch. What changed is where the
  tap is offered:
  - **once, on arriving at home**, on every personal phone that was not asked yet, a child's
    own phone included: a sheet that says what would come (appointments, birthdays, the
    day), *Benachrichtigungen einschalten* and *Nicht jetzt*. Shown once, also to phones
    that already ran the app; not on the arrival that offers the colours
    ([20, "The first look"](20-onboarding.md)), and not after *Brauchen wir nicht*;
  - the getting-started row *Erinnerungen einschalten* for guardians, as before;
  - **where a reminder is chosen**: an event's *Erinnerung vorher* says under the field
    when this phone will not show it, with the same button;
  - Einstellungen → Benachrichtigungen, whose first row is this state
    ([21](21-household-settings.md#notifications)).
- **A test.** While allowed, *Testen* shows one notification at once: the proof that
  the phone shows them, and what they look and sound like.
- **On time (Android).** Android delivers an inexactly scheduled notification within a
  window of up to about an hour, which makes "15 minutes before" useless. The app schedules
  exactly wherever the system allows it (`SCHEDULE_EXACT_ALARM`). Android 14 and later leave
  that access off for a newly installed app: the row then says so and *Pünktlich erinnern*
  opens the system's switch ("alarms and reminders"). Without it reminders are scheduled
  inexactly, as before. `USE_EXACT_ALARM`, which needs no consent, was not chosen: Google
  Play keeps it for alarm clocks and calendar apps and asks for a declaration.
- **Kinds.** Each subject is a notification channel on Android (morning summary,
  appointments, birthdays, shopping, school, pocket money): appointments and a shopping
  trip are shown over what the person is doing, the others arrive quietly. The status bar
  shows the app's own one-colour mark.
- **A new plan replaces only what is still to come.** What the phone has already shown
  stays until the person has seen it; a reminder keeps its number from plan to plan, so it
  is never shown twice.

## Design system

Concrete values — palette, typefaces, icon sets, shape and motion tokens — are in
[17 — Design System](17-design-system.md); the rules below are what they implement.

- **Member colour is the primary wayfinding device.** Each person has a colour used
  consistently across calendar, tasks and board. Always paired with an initial or avatar,
  because colour alone fails for colour-blind viewers and at a distance (NFR-13).
- Type scale steps up per register: base 14–16 px adult, 18–20 px kid, 24–32 px kiosk.
- Touch targets: 44 px adult, 56 px kid and kiosk.
- Contrast WCAG AA minimum; the kitchen is bright in the morning and dim at night, so a
  dark variant is not cosmetic.
- Icons carry meaning for children who are still learning to read, so pick one coherent set and use it for chores,
  categories and rewards consistently.
- Motion: brief and purposeful — the points-fly-to-balance animation on task completion
  is doing real motivational work and deserves care.
- **Presence needs a second channel besides colour.** Six states across a household's
  members is more than colour can carry, so each state has a fill treatment as well: solid (arbeitet),
  hatched (Homeoffice), arrow-ended (Dienstreise), outlined (frei). Verified in greyscale
  before it ships (NFR-13).
- **Subjects get an icon each**, chosen from the same set as chores and categories. A
  first-grader reads 🏃 long before "Sport", and the icon is what survives being
  seen from two metres.
- Nothing in the kiosk register is smaller than 24 px (NFR-16). If a zone does not fit at
  that size, it loses content, not type size.

## Language

German, English, French and Spanish throughout the application and server responses
(NFR-14). Code, comments and developer documentation remain English; family guides remain
German/English. Flutter's `gen-l10n` uses `app/l10n/app_en.arb` as the template and
`app_{de,fr,es}.arb` beside it. Every message and placeholder must be complete in all four
in the same change; no literal user-facing text in widgets. Tone matters when the reader
is seven. Check ICU plurals and layouts as well as catalogue parity.

The app follows the device language, including regional variants such as `fr-CA` and
`es-MX`; unsupported languages fall back to German. Each installation can fix its own
language under Settings → Language (`appLanguageProvider` in `core/l10n/app_language.dart`,
kept in the device's secure storage like the appearance, never on the server; the web app
keeps it in the browser). The phone's reminders follow the same choice. New families store the matching
`de-DE`, `en-GB`, `fr-FR` or `es-ES` locale. Native iOS permission prompts follow the same
four-language rule. Existing screens need FR/ES layout checks, not a new screen or an
automatic expansion of the guide's DE/EN screenshot matrix.

### Regional German

German is written as the family's country writes it. `app_de.arb` is the German of Germany;
`app_de_CH.arb` (Switzerland and Liechtenstein) and `app_de_AT.arb` (Austria) hold only the
strings that differ: Swiss German writes `ss` for every `ß` (a test enforces it) and uses
*Ämtli* for chores, *Lektion* for a school lesson, *Thek*, *Turnsachen*, *Zmorge/Zmittag/
Znacht/Zvieri*, *Mittagstisch*, *Velo*, *Omeletten*, *Hoi*; Austrian German uses *Jause*,
*Palatschinken*, *Erdäpfel*, *Mistkübel*, *Servus* and *Jänner* (dates too: Flutter ships no
Austrian date symbols, so `AustrianDatesDelegate` registers a copy of the German ones).

Which German a device shows (`effectiveAppLocale` in `core/l10n/app_locale.dart`):

1. A variant chosen under Settings → Language wins: a German family member in a Swiss
   family picks *Deutsch (Deutschland)* and keeps it.
2. Otherwise the language is the chosen one or the device's, and German follows the country
   of `household.region` (`CH` of `CH-ZH`), the setting that already decides holidays and
   country defaults. Without a region (or before a family is joined) the region of the
   device's German decides, else the German of Germany.

A plain `de`, chosen before the variants, follows the family. The household's *Sprache auf
der Wand* (holiday names) offers `de-DE`, `de-CH` and `de-AT` too. Server-produced text and
seeded examples stay in the German of Germany for now.

Server-produced text — notifications, ICS summaries, MCP and Shortcuts responses — lives
in language catalogues in `supabase/functions/_shared/`, supporting the same four languages
under each endpoint's existing selection rules. Email alone uses the installation's
`MAIL_LANGUAGE` (`de/en/fr/es`, default `de`): subject, HTML and plain text in one language,
for hook and SMTP alike, independent of device, household or recipient metadata.
FR/ES app privacy/legal links use existing English website pages; the website is DE/EN.
