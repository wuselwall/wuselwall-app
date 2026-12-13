# 21 — Household settings and curated defaults

*Added 2026-10-11.* The specification was written against one real family, and many of
its "leanings" were really that family's answers: two children aged 7 and 9, Berlin
schools, a shift rota, a warm meal at dinner on school days. This document separates the
product from the household it was first designed for:

> Every choice that one household would answer differently from another is a **setting
> with a curated default**, never a constant in code and never an assumption in a spec.

A household that changes nothing gets a carefully reasoned setup. A household that
differs changes a setting rather than waiting for a release.

## The reference household

The specs, mockups, demo build (`app/lib/main_demo.dart`), documentation screenshots and
`supabase/seed.sql` all use one example household:

| Member | Role | Example of |
|---|---|---|
| **David** | guardian | an adult with a home-office baseline who travels for work at short notice |
| **Sarah** | guardian | an adult on a shift rota that repeats but is revised monthly |
| **Olivia**, 9 | member | an older child: reads fluently, understands saving up points |
| **Jack**, 7 | member | a younger child: icon-led, needs quick rewards and forgiving streaks |

They live in Berlin, and the children go to two different schools. When a spec says
"Sarah's Dienstplan", read it as "a rota like the reference household's". Nothing in
code, schema or tests may depend on the number of members, their ages, their roles
beyond `guardian`/`member`, the region or the schools.

## What is a setting, and what is not

| Kind | Example | Where it lives |
|---|---|---|
| **Identity of an entity** | household name, timezone; a member's name, role, colour, birthday, baseline presence | Typed columns on `household` and `profile`, as today ([04](04-data-model.md#identity)) |
| **A tuning of behaviour** | points for a new duty, joker days, week-board rollover, night hours | A **setting**, below |
| **Starter content** | five starter chores, three rewards, shopping lists and categories, a subject list | Ordinary rows, offered when the household is created (J1) and owned by the household from then on |
| **A design rule** | no negative points, no leaderboard, six presence states | Fixed. Listed at the end so it is not re-asked as a setting |

Starter content differs from a default in one way: once created, it is the household's
data. Improving the starter set later does not touch households that already exist.
Improving a *default* does reach every household that never changed it (see below).

## Model

```
setting_definition               -- the catalogue, written by migrations only
  key TEXT PRIMARY KEY,                         -- 'tasks.jokers_per_month'
  scope ENUM('household','member','device'),
  type ENUM('boolean','integer','time','enum','weekday_time','time_range'),
  default_value JSONB,                          -- the curated default
  constraints JSONB,                            -- {min, max} or {values: [...]}
  since_migration TEXT

household_setting                -- only what a household changed
  household_id, key → setting_definition,
  profile_id NULL, device_id NULL,              -- set for member and device scope
  value JSONB, updated_at, updated_by_profile_id
  UNIQUE (household_id, key, profile_id, device_id)
```

- **An unchanged setting has no row.** The effective value is the row's value if one
  exists, otherwise the definition's default. A better default shipped in a migration
  therefore reaches every household that never touched the setting. Households that did
  change it keep their own value.
- `api.settings` (a `security_invoker` view) returns every definition with its
  effective value and an `is_default` flag. The settings screen uses that flag to show
  "Default" or "angepasst" and to offer **reset to default**.
- `api.set_setting(p_actor, p_key, p_value, p_profile_id, p_device_id)` validates the
  value against the definition's type and constraints, and raises `WW-SET-001` when it is
  out of range. `api.reset_setting(...)` deletes the row. Household-scope and device-scope
  writes are guardian actions with PIN step-up. A member may change their own
  member-scope settings where the catalogue marks them *self*.
- Both functions write an audit row, like every other write.
- **Why rows of JSON and not one typed column per setting:** each new setting would be an
  `ALTER TABLE`, and "is this still the default?" could no longer be answered. The
  definition table keeps type checking in SQL, and pgTAP asserts that every default
  satisfies its own constraints.
- Every setting has a one-line explanation in both ARB files, shown under the control.
  The *Context* column below is the source for that line.

## Household creation

How a household starts is [20 — Onboarding, J1](20-onboarding.md#j1--start-a-family):
family name, the founder's own name, the other members, with timezone and locale from the
device. This spec adds **nothing to ask** there, only three rules:

1. Everything not asked starts at its curated default and is changed under Einstellungen.
2. **Region** (`household.region`) is not asked at creation. It drives the school holidays
   and the public holidays, so it is asked when the first school is added, with the country
   prefilled from the device locale.
3. J1's starter examples are the **starter content** below, each set on by default and
   removable: shopping lists with categories, starter chores, starter rewards, starter
   badges. The subject list is offered when the first school is added.

## Catalogue of curated defaults

Status: **proposed** until confirmed in the defaults issue
([#10](https://github.com/wuselwall/wuselwall-app/issues/10)). A row marked
**decided** was settled in [14](14-open-questions.md). *Scope* says who the setting
belongs to; *self* means a member may change it for themselves.

### Household and members

| Key | Scope | Default | Range | Context | Source |
|---|---|---|---|---|---|
| `household.region` | household | asked with the first school, country from the device | region picker: any OpenHolidays subdivision (`DE-BE`, `AT-NÖ`, `CH-ZH-ZH-ZH`, `LI`) | Proposes the timezone; the public holidays of the region apply automatically, and Ferien are imported from it. Changeable under Einstellungen. Hand-entered holidays work in any region. *Decided 2026-10-14* | Q18 |
| `household.kid_shopping` | household | off (on for families that existed on 2026-11-04) | on · off | Whether children have the shopping list: the kid register's tab, the simple view's card, and, on the tablet for everyone and the wall, the list while nobody or a child is chosen. Off so that a child's bar and day stay about the child; a family whose children do help with the list switches it on | [09](09-clients-and-ux.md#screens-by-register) |
| `household.kid_calendar` | household | on | on · off | Whether children look ahead: their own appointments for today and the next three days. Off: only today, and the tablet for everyone has no Calendar tab while nobody or a child is chosen. On by default: the look ahead is the child's own plan. *Decided 2026-11-28* | [09](09-clients-and-ux.md#screens-by-register) |
| `board.member_label` | household | full name | name · initial | The kitchen is private, and a name is easier to read than an initial at two metres. A household with frequent visitors may prefer initials | Q27 |
| `member.completion_sound` | member, self | on | on · off | Ticking a chore off makes a short sound. The sound is part of the motivation for a young child; a child may switch it off | [06](06-module-tasks.md#screens) |

### Functions

*Decided 2026-11-29 ([ADR-024](adr/ADR-024-modules.md)); the switches are in the catalogue
(migration `20261130100000_modules.sql`) and each module comes under its switch in its own change.* One
household setting per module, changed by a guardian under Einstellungen → Familie →
*Funktionen*. Off hides the module everywhere (tab, Today, wall, kid home, its settings group,
its notifications, search) and keeps its data. A module's other settings below apply only
while it is on.

| Key | Scope | Default | Values | Why |
|---|---|---|---|---|
| `module.tasks`, `module.shopping`, `module.meals`, `module.school`, `module.trips`, `module.rituals`, `module.services`, `module.assistants` | household | on for existing families; chosen at household creation by new ones | on · off | Families differ in what they want from the app; a function nobody uses is clutter on every screen |
| `module.<id>` of a module added by a later release: `module.pocket_money` (migration `20261201100000_pocket_money.sql`), `module.photos` (migration `20261213110000_photos.sql`) | household | off, for existing and new families | on · off | A new function is offered, not imposed |

The calendar and Wusel are not functions: they are part of every installation.

*Built 2026-11-30 (issue #344):* a new family chooses its functions at creation, on one screen
after H2 on the device that created it ([20, Choosing the functions](20-onboarding.md#choosing-the-functions)).
The screen starts from these defaults and writes only the switches the founder changed, with
`api.set_setting`; everything else is this section's switches as described above.

### Tasks and gamification (M1.2)

| Key | Scope | Default | Range | Context | Source |
|---|---|---|---|---|---|
| `tasks.points.duty_default` | household | 1 | 0–3 | Duties are expected of everyone, so they earn little or nothing. The streak is their reward. Paying well for everything teaches that unpaid help is not a thing | Q4 [#6](https://github.com/wuselwall/wuselwall-app/issues/6), Q5 [#7](https://github.com/wuselwall/wuselwall-app/issues/7) |
| `tasks.points.bonus_default` | household | 5 | 1–50 | One bonus task buys the cheapest starter reward. That keeps the reward within days for a younger child | Q4 [#6](https://github.com/wuselwall/wuselwall-app/issues/6) |
| `tasks.kind_default` | household | duty | duty · bonus | A new chore is a duty unless someone deliberately makes it a bonus. That keeps the earning surface narrow | Q5 [#7](https://github.com/wuselwall/wuselwall-app/issues/7) |
| `tasks.verification_default` | household | off | on · off | Verification turns every chore into an inspection, so use it only on high-value bonus tasks | [06](06-module-tasks.md#verification) |
| `tasks.jokers_per_month` | household, overridable per member | 1 | 0–5 | Per streak, per calendar month, used automatically. One sick day must not wipe out a three-week streak. A younger child can be given more | Q7 [#9](https://github.com/wuselwall/wuselwall-app/issues/9) |
| `tasks.reward_approval_default` | household | required | required · self-serve | A guardian approves each redemption with the PIN. Self-serve suits only trivial rewards | [06](06-module-tasks.md#rewards) |

Points never convert to money in v1 (Q6, proposed in [#8](https://github.com/wuselwall/wuselwall-app/issues/8)). That is a design rule rather than a
setting, and allowance payouts stay in M4.

<a id="starter-content"></a>**Starter content.** Five chores:

| Chore | Kind | Assignment | Points |
|---|---|---|---|
| Tisch decken | duty | rotating, daily | 1 |
| Spülmaschine ausräumen | duty | rotating, daily | 1 |
| Zimmer aufräumen | duty | each, Saturdays, with verification | 2 |
| Müll rausbringen | bonus | open, weekly | 5 |
| Beim Kochen helfen | bonus | open, weekly | 8 |

Three rewards: *Samstagsfilm aussuchen* (5), *15 Minuten länger aufbleiben* (15) and
*Ausflug nach Wahl* (50), in the 1 : 3 : 10 ratio. Four badges: first chore, a 7-day
streak, 25 chores, 100 points.

### Calendar, presence and school (M1.3)

| Key | Scope | Default | Range | Context | Source |
|---|---|---|---|---|---|
| `calendar.members_edit_own_events` | household | on | on · off | Children create and edit events they attend themselves ("Kindergeburtstag bei Ben"). Deleting someone else's event stays a guardian action | Q8 **decided** |
| `calendar.key_default` | household | all | whole-family · all · none | Decides which new events go on the kitchen board without anyone ticking the box. All since issue #381 (2026-12-03, migration `20261203100000`): a family expects a new event on the wall and takes off the few that do not belong there | Q25 |
| `calendar.tentative_nudge` | member, self | 19:00 the evening before | time | Asks the owner whether a tentative entry is happening ("Fährst du morgen …?"), so it does not stay uncertain until it starts | [15](15-module-school-timetable.md#flexible-and-uncertain) |
| `school.members_report_changes` | household | off | on · off | Only guardians maintain the timetable and enter Entfall or Vertretung. A child's report goes through a parent | Q23 **decided** |
| `school.equipment_hint` | household | on | on · off | Shows "Morgen brauchst du: Sportsachen" from tomorrow's subjects (FR-7.12). Switches off only the subjects' equipment: one-off things a person noted for the day (FR-7.15) always show | FR-7.12 |

**Defaults for a new feed token** apply per token when it is created:

| Kinds | Presence | School | Chores |
|---|---|---|---|
| appointments only | off | off | off |

Turning any of these on is one deliberate checkbox on that token
([05](05-module-calendar.md#url-and-authentication)). These defaults settle Q9 and Q24.

**Starter content when a school is added:**

- A **bell-time template**: 45-minute Stunden from 08:00, a 20-minute break after the
  2nd and the 4th, 5 minutes otherwise. Edited to match the school's sheet.
  Since 2026-12-12 (issue #388, [15](15-module-school-timetable.md#the-pieces)) the list on
  the school page and the guided setup also take **named times** (*Ankunft*, *Verabschiedung*,
  *Auffangzeit*, *Mittagstisch*: no lesson, no subject, on chosen weekdays), always ordered by
  time; a kindergarten is a school of its own with its own list.
- A **subject list** with colours and icons, following the school's region (*added
  2026-10-14, lists revised 2026-10-23 after the research in
  `specs/research/school-subjects/`*). Names and short names are the ones the region's
  sheets print, so a scanned sheet matches them:
  - **Germany** (and any country without a list of its own): Deutsch D, Mathematik Ma,
    Sachunterricht SU, Englisch E, Musik Mu, Kunst Ku, Werken We, Religion/Ethik Rel,
    Förderunterricht Fö; Sport Sp and Schwimmen Sw, which are notable by default and carry an
    equipment note;
  - **Austria** (the names of 2023/24): Deutsch D, Mathematik M, Sachunterricht SU, Englisch E,
    Kunst und Gestaltung KuG, Musik Mu, Technik und Design TD, Religion Rel, Förderunterricht
    FU, Bewegung und Sport BS (notable, Sportsachen);
  - **German-speaking Switzerland and Liechtenstein** (Lehrplan 21 fields): Deutsch D,
    Mathematik M, Natur, Mensch, Gesellschaft NMG, Englisch E, Französisch F, Bildnerisches
    Gestalten BG, Textiles und Technisches Gestalten TTG, Musik Mu, Bewegung und Sport BS
    (notable, Sportsachen), Medien und Informatik MI;
  - **Romandie** (GE, VD, NE, JU, and a bilingual canton when the app runs in French; PER
    fields): Français FRA, Mathématiques MAT, Allemand ALL, Anglais ANG, Sciences de la nature
    SCN, Histoire HIS, Géographie GEO, Arts visuels AVI, Activités créatrices manuelles ACM,
    Musique MUS, Éthique et cultures religieuses ECR, Éducation physique EPH (notable);
  - **Ticino** (and a bilingual canton when the app runs in Italian): Italiano ITA, Matematica
    MAT, Tedesco TED, Francese FRA, Studio d'ambiente AMB, Educazione visiva EVI, Educazione
    alle arti plastiche APLA, Educazione musicale EMU, Educazione fisica EFI (notable);
  - **France**: Français FR, Mathématiques MATHS, Anglais ANG, Questionner le monde QLM,
    Sciences et technologie SCI, Histoire-géographie HG, Enseignement moral et civique EMC,
    Arts plastiques ARTS, Éducation musicale EM, EPS (notable) and Natation NAT (notable);
  - **Spain**: Lengua Castellana y Literatura LCL, Matemáticas MAT, Inglés ING, Conocimiento
    del Medio CM, Educación Plástica y Visual PLAS, Música MUS, Religión REL, Atención
    Educativa AE, Valores Cívicos y Éticos VCE, Tutoría TUT, Educación Física EF (notable);
    Navarra adds Euskara eta Literatura EUS. The regions whose sheets print the co-official
    language get the list in that language (*revised 2026-10-23 after real sheets*):
    **Catalonia, the Balearics and Valencia** in Catalan (Llengua Catalana i Literatura CAT,
    or Valencià: Llengua i Literatura VAL in Valencia; Llengua Castellana CAST, Matemàtiques
    MAT, Anglès ANG, Coneixement del Medi MEDI, Educació Plàstica PLAS, Música MUS, Religió REL,
    Valors VALORS, Tutoria TUT, Lectura LECT, Educació Física EF), the **Basque Country** in
    Basque (Euskara EUS, Gaztelania GAZT, Ingelesa ING, Matematika MAT, Ingurunea INGU, Musika
    MUS, Plastika PLAS, Erlijioa REL, Balio Zibiko eta Etikoak BAL, Tutoretza TUT, Gorputz
    Hezkuntza GH), **Galicia** in Galician (Lingua Galega LG, Lingua Castelá LC, Matemáticas
    MAT, Inglés ING, Coñecemento do Medio CM, Plástica PLAS, Música MUS, Relixión REL,
    Alternativa ALT, Valores Sociais e Cívicos VSC, Titoría TIT, Educación Física EF).
  A country without a list follows the app's language (French or Spanish, else German). The
  app sends its language with the school (`language` in `school_save`); the previous app
  release sends none and gets the German, Austrian or Swiss German list. The list is written
  only into an empty subject list, and the family renames or removes any of it. Starter
  content is example data, not a rule of the module.
- A new timetable is `weekly`. A/B weeks are switched on per timetable.
- Hort and Betreuung are `care` rows on the timetable, not presence entries (Q22,
  decided).

### Meals (M1.4)

| Key | Scope | Default | Range | Context | Source |
|---|---|---|---|---|---|
| `meals.warm_meal.school_day` | household | dinner | lunch · dinner · both · none | The warm meal on the board. On school days children often eat lunch at school or Hort. *Both and none added 2026-11-01*: both puts lunch above dinner in the board's cell (`days[i].meals`), none leaves the day's meal row empty; what needs one meal (a wish, the Tischfrage at the warm meal when not both) takes dinner. *Since 2026-11-04 the app shows two toggle buttons, lunch and dinner: both on stores `both`, both off `none`* | FR-8.4 |
| `meals.warm_meal.free_day` | household | lunch | lunch · dinner · both · none | Weekends and holidays | FR-8.4 |
| `meals.away_means_not_eating` | household | on | on · off | `travel` or `away` presence over the meal's slot marks that member as not eating, so most days need no input | [07](07-module-meals-shopping.md#views) |
| `meals.care_lunch_cutoff` | household | 14:00 | time | A child whose care row runs past this time is out for lunch | [07](07-module-meals-shopping.md#views) |

*Added 2026-10-14, no new setting:* a public holiday of the household's region counts as a free day for the warm meal (`meals.warm_meal.free_day`), and the meal suggestions ("Oft bei uns", "Lange nicht gegessen", after 90 and 60 days) need no setting either.

### Shopping

**Starter content:** three lists, each with its own categories:

- **Supermarkt**, the default list and the only one on the wall: Obst & Gemüse, Brot &
  Backwaren, Kühlregal, Fleisch & Fisch, Vorrat, Getränke, Tiefkühl, Haushalt.
- **Drogerie:** Körperpflege, Gesundheit, Baby & Kind, Putzmittel.
- **Baumarkt:** Werkzeug, Elektro, Garten, Farbe.

Lists can be renamed, added and removed, and any of them can become the default.
The wall may add items by tile (Q33): a design rule, not a setting. Whether children may
(Q30) is `household.kid_shopping`, which since 2026-11-28 covers the kid register, the
simple view and a shared device with nobody chosen
([09](09-clients-and-ux.md#screens-by-register)).

### Pocket money

*Added 2026-12-01 (issue #346, [31](31-pocket-money.md)).* These apply only while
`module.pocket_money` is on. In the app they live in the group *Taschengeld* of their own
(the two notifications under Personal → Notifications); see
[Where the settings live](#where-the-settings-live). The currency row is the catalogue's
ordinary choice; after the first booking the server refuses a change with
`money_currency_locked`, which the app explains. No amount is preset: a child's allowance is not a setting but
its rule, set per child, because families differ too much for a curated default.

| Key | Scope | Default | Range | Context | Source |
|---|---|---|---|---|---|
| `pocket_money.currency` | household | the country's (CHF for CH and LI, GBP for GB, USD for US), else EUR | CHF · EUR · GBP · USD | The currency every account of the family is kept in. Fixed by the family's first booking: from then on it can be neither changed nor reset, so a move to another country does not turn francs into euros | [31](31-pocket-money.md#settings) |
| `pocket_money.allow_advance` | household | off | on · off | Whether a payout, a purchase or a confirmed request may take a balance below zero. Off: a child cannot spend money it does not have yet, which is the lesson most families want | [31](31-pocket-money.md#settings) |
| `pocket_money.on_wall` | household | off | on · off | Whether the wall shows each child's savings goal as a bar, without any amount. Off: amounts and goals on a kitchen wall are read by every visitor | [31](31-pocket-money.md#settings) |
| `notify.pocket_money_request` | member, self | on | on · off | For a guardian: a notice on Heute (and the app's notification) when a child asks for a payout | [31](31-pocket-money.md#notices) |
| `notify.pocket_money_booked` | member, self | on | on · off | For a child: the app's notification when something is booked on its account, the allowance included | [31](31-pocket-money.md#notices) |

### Photos

*Added 2026-12-13 (issue #410, [32](32-photos.md), ADR-025).* These apply only while
`module.photos` is on. The source itself (address, key, album) is not a setting: it is the
row a guardian keeps with `api.photo_source_set`.

| Key | Scope | Default | Range | Context | Source |
|---|---|---|---|---|---|
| `photos.screensaver` | household | on | on · off | Whether the idle wall shows the family's pictures as a slideshow | [32](32-photos.md#the-walls-slideshow) |
| `photos.screensaver_minutes` | household | 5 | 2–60 | Minutes without a touch before the slideshow starts | [32](32-photos.md#the-walls-slideshow) |
| `photos.memories` | household | on | on · off | Whether Heute shows the pictures taken on this day in earlier years | [32](32-photos.md#memories) |
| `photos.trip_weeks` | household | 4 | 0–12 | Weeks after a trip during which its pictures are among the day's sets; 0 switches them off | [32](32-photos.md#trip-pictures) |

### The kitchen display

| Key | Scope | Default | Range | Context | Source |
|---|---|---|---|---|---|
| `board.rollover` | household | Saturday 12:00 | weekday + time | When the board moves to the coming week. Sunday-evening planning wants next week; Saturday morning still wants this week | Q26 |
| `board.day_parts` | household | 12:00 · 17:00 | two times | Where the appointment zone splits morning, afternoon and evening | [09](09-clients-and-ux.md#the-zones) |
| `device.night_hours` | device | 21:00–06:00 | time range | When the kiosk switches to the amber night theme | [17](17-design-system.md) |
| `device.idle_revert_seconds` | device | 60 | 30–300 | How long a tapped profile or detail view stays open before the kiosk returns to the board *(Not offered in the app since 2026-10-24: nothing reads it yet, so the default applies.)* | [08](08-users-auth-permissions.md#profile-switching-ux) |

Member order on the board is `profile.sort_order`. New members are appended, and the
order can be changed by dragging.

### Notifications

| Key | Scope | Default | Range | Context | Source |
|---|---|---|---|---|---|
| `notify.morning_summary` | member, self | on, 07:00 | off · time | Today's tasks and events for that member. Pending redemptions appear here for guardians | Q13 |
| `notify.event_reminder` | member, self | off | off · 5–120 min | A push before an event starts. An event with a reminder of its own uses that instead, for everyone it concerns ([05](05-module-calendar.md#a-reminder-for-one-event)) | Q13 |
| `notify.packing_reminder` | member, self | on, 19:00 | off · time | *Added 2026-10-16.* "Für morgen einpacken" the evening before a school day with equipment, a local notification: every child's things on an adult's phone, a child's own on theirs. Off with `school.equipment_hint`, except the one-off things noted for the day (FR-7.15), which it still names, also for a child without a timetable | FR-7.12 |
| `notify.shopping_start` | member, self | on | on · off | *Added 2026-11-14 (issue #242).* A notice on Heute and, while the app runs, a banner or a local notification when another adult taps *Einkaufen gehen* ("Sabine kauft gerade ein (Supermarkt). Brauchst du noch etwas?"). Adults only, never the shopper, children or the wall. Off: neither, and the shopper's count is one lower. A closed app is not reached (Q47). [07, "Telling the others"](07-module-meals-shopping.md#telling-the-others-added-2026-11-14-issue-242) | #242 |
| `notify.birthday_reminder` | member, self | on, 08:00 | off · time | *Added 2026-12-12 (issue #390).* On the morning of a birthday the phone says whose it is ("Oma hat heute Geburtstag", "Oma wird 70"), a local notification: the other members' and the birthday list's ([27](27-family-rituals.md#the-birthday-list)), never the person's own. A server without the row shows none and plans none | #390 |
| `notify.task_verified` | member, self | off | on · off | A push when a guardian verifies a chore and points are credited *(Not offered in the app since 2026-10-24: nothing reads it yet, so the default applies.)* | Q13 |
| `notify.redemption_request` | member, self (guardians) | off | on · off | An immediate push when a child requests a reward *(Not offered in the app since 2026-10-24: nothing reads it yet, so the default applies.)* | Q13 |

Over-notifying in week one trains a family to ignore the app, so the defaults stay few:
the morning summary, and what is rare or asked for by what the family set up (a
birthday, the packing list, somebody leaving for the shop, pocket money). The reminder
before every appointment is opt-in.

**The group Benachrichtigungen** *(2026-12-12, issue #390)*. These settings have a group
of their own on a person's phone, because "why does my phone say nothing" is asked there
and not under Personal. Its first row is the phone itself: whether the system lets the
app show notifications, with the one action that changes it
([09, "Asking for notifications"](09-clients-and-ux.md#asking-for-notifications)), a test
notification, and on Android the access that makes a reminder come at its minute. Under
it one section per subject, in the order a day meets them (the morning, appointments,
birthdays, shopping, school, pocket money), a module's only while the module is on. The
sections are also the categories Android lists for the app in its own settings (one
notification channel each), where a person sets the sound or silences one kind.

### A lighter day

*Added 2026-10-24 with [ADR-020](adr/ADR-020-a-lighter-day.md); not built.* Every ritual is
on by default, because the M1.6 trial judges them ([27](27-family-rituals.md#how-the-trial-judges-the-rituals))
and a default that is off cannot be judged. Einstellungen → Familie → *Rituale* groups the
household rows, and the member and device rows sit with Appearance. The **Basic** view of
[09](09-clients-and-ux.md#screens-by-register) gains `member.wusel` (switching Wusel off must
be easy to find), `rituals.table_question`, `meals.wishes` and `rituals.week_review`.
Everything else here is under **Erweitert**, including each occasion and the pixel shift.

| Key | Scope | Default | Range | Context | Source |
|---|---|---|---|---|---|
| `member.wusel` | member, self | `auto`: children lively, adults quiet | auto · lively · quiet · off | How present Wusel is for this member. *Quiet* means still, and only in empty states and on special days | [25](25-wusel.md#settings) |
| `member.wusel_outfit` | member, self | none | none · eight outfits | What Wusel wears for this member. Free from the start, never earned | [25](25-wusel.md#outfits) |
| `device.wusel` | device | lively | lively · quiet · off | Wusel on a wall or shared device while no member is active | [25](25-wusel.md#settings) |
| `device.sounds` | device | `auto`: kiosk off, others on | auto · on · off | Silences a device; `member.completion_sound` still governs the member. Never at night | [26](26-colour-and-ambience.md#sound-and-haptics) |
| `device.sky` | device | on | on · off | The time-of-day sky behind the board's and Today's header | [26](26-colour-and-ambience.md#day-phases) |
| `device.pixel_shift` | device | `auto`: kiosk on, others off | auto · on · off | Shifts the whole screen by up to 2 px every 10 minutes against OLED burn-in. The OS's own protection does not cover a static full-screen app. *Decided 2026-10-24* | [26](26-colour-and-ambience.md#protecting-the-wall), Q54 |
| `ambience.season`, `ambience.birthdays`, `ambience.ferien` | household | on | on · off | Seasons, birthday bunting and the holidays' first and last day in the sky | [26](26-colour-and-ambience.md#seasons-and-occasions) |
| `ambience.advent`, `ambience.easter_western`, `ambience.easter_orthodox` | household | `auto`: by the country of `household.region` | auto · on · off | Easter is computed each year, Western and Orthodox separately. *Decided 2026-10-24.* Since 2026-11-01 the app shows every `auto · on · off` holiday as a switch that shows what `auto` means in the family's country; a change writes `on` or `off`, the row's reset goes back to `auto` | [26](26-colour-and-ambience.md#defaults-per-country), Q52 |
| `ambience.christmas`, `ambience.st_nicholas`, `ambience.national_day` | household | `auto`: by the country of `household.region` | auto · on · off | A tree from 24 to 26 December (6–7 January by the Julian calendar), Saint Nicholas' boot on 6 December (5th in NL), the country's flag on its national day. *Added 2026-11-01* | [26](26-colour-and-ambience.md#defaults-per-country) |
| `ambience.new_year` | household | off | on · off | Small fireworks in the night sky on 31 December and 1 January | [26](26-colour-and-ambience.md#seasons-and-occasions) |
| `rituals.countdown_days` | household | 7 (14 until 2026-11-04) | 7–60 | How far ahead Vorfreude starts counting | [27](27-family-rituals.md#vorfreude) |
| `rituals.countdown_return` | household | on | on · off | "Papa ist in 2× schlafen zurück" for an adult's travel of two nights or more | [27](27-family-rituals.md#vorfreude) |
| `rituals.countdown_birthday_list` | household | off | on · off | Whether the birthdays of the birthday list count down like a member's; an entry's own choice comes before it. *Added 2026-11-29* | [27](27-family-rituals.md#the-birthday-list) |
| `meals.wishes` | household | children | children · everyone · off | Who may wish a meal | [27](27-family-rituals.md#wunschessen) |
| `meals.wishes_per_week` | household | 1 | 1–3 | Open wishes per member | [27](27-family-rituals.md#wunschessen) |
| `rituals.table_question` | household | warm meal | warm meal · lunch and dinner · off | When the Tischfrage appears | [27](27-family-rituals.md#tischfrage) |
| `rituals.table_question.lunch`, `.dinner` | household | 11:30–13:30, 17:30–19:30; by country: ES 13:30–15:30 and 20:00–22:00, FR dinner 19:00–21:00 | time range | The meal windows; there are no meal times anywhere else | [27](27-family-rituals.md#tischfrage) |
| `rituals.table_question_age_limit` | household | off | 6–16 or off | Hides the questions from this age upwards. The questions themselves follow the children's ages. *Added 2026-11-04, replacing `rituals.table_question_deck`, which stays in the catalogue only for the previous app release* | [27](27-family-rituals.md#tischfrage) |
| `rituals.week_review` | household | Sunday 16:00 | weekday + time · off | When "Unsere Woche" opens; it stays until 10:00 the next morning | [27](27-family-rituals.md#wochenrückblick) |

## Where the settings live

*Regrouped 2026-10-24.* The settings screen is a short list of groups; each opens its own page
(`/settings/<group>`). The map is `app/lib/features/settings/application/settings_groups.dart`;
a test checks that every key with a title is placed in exactly one group.

| Group | Holds |
|---|---|
| Personal (someone must be acting) | Wusel: `member.wusel`, `member.wusel_outfit` · `member.completion_sound` · Siri and assistants (Advanced, not on the wall, while `assistants` is on): Apps and automations, the keys of [12](12-mcp-and-assistants.md) |
| Notifications (personal phone only, someone must be acting; *2026-12-12*) | this device: whether the phone may show them, the way to allow it, a test · the morning: `notify.morning_summary` · appointments: `notify.event_reminder`, `calendar.tentative_nudge` (Advanced) · birthdays: `notify.birthday_reminder` · shopping: `notify.shopping_start` · school: `notify.packing_reminder` · pocket money: `notify.pocket_money_request`, `notify.pocket_money_booked` (each module's section while the module is on) |
| Family | family profile (name, time zone, export, delete) · `household.region` · home for trips (while `trips` is on; the editor of [30](30-trips.md), also without Wetter und Karten) · Members (reorder, add, invite) · usual week · `household.kid_shopping` · `household.kid_calendar` |
| Tasks and rewards | `tasks.*` |
| Calendar and school | `calendar.members_edit_own_events`, `calendar.key_default`, `school.*` · Ferien and free days (Advanced, core: the family's holidays page `/settings/holidays`, whatever is switched off) · Connections (Advanced): calendar feeds, subscribed calendars, Wetter und Karten (while `services` is on) |
| Meals | `meals.*`, including the wishes |
| Pocket money (only while `pocket_money` is on, [31](31-pocket-money.md); "Sackgeld" in Swiss German) | Konten der Kinder (opens the children's accounts, `/pocket-money`) · `pocket_money.currency` · `pocket_money.allow_advance` · `pocket_money.on_wall` |
| Rituals | table question (`rituals.table_question*`, "Our questions") · `rituals.week_review` · countdowns (`rituals.countdown_*`) |
| Celebrations and seasons | through the year (`ambience.season`, `.ferien`, `.birthdays`) · holidays in the year's order (`ambience.easter_*`, `.national_day`, `.st_nicholas`, `.advent`, `.christmas`, `.new_year`) |
| Kitchen wall | `board.*` |
| Devices | this device: language, appearance (light, dark or automatic, and the colour themes of [17](17-design-system.md#themes); kept on the device, not a server setting), `device.*` · all devices: the list, connect, rename, revoke |
| Account and security (personal phone only) | sign-in methods, password, two-factor, PIN, passkeys, leaving the family, deleting the account |
| Server (Advanced, builds that chose a server) | address and QR code, switching server |
| Help and about | getting started, versions, licences |

*Modules (ADR-024, 2026-11-30).* A row whose widget belongs to a module (the learned words, "Our questions", Apps and automations, home for trips, Wetter und Karten) is placed by the map and drawn by its module through `settingsTileSlot` (`features/settings/application/settings_slots.dart`); while the module is off nothing draws it, so neither the page nor the search shows it, and a group left empty has no tile (the Meals group goes with the meal plan, its wishes included). Leaving a server empties what every module keeps on the device (`serverLeaveSlot`), switched on or not.

Where the rows that the modules work brought live:

| Row | Group, view | Page | Shown while |
|---|---|---|---|
| Ferien and free days | Calendar and school, Advanced | the family's holidays (`features/region/ui/holidays_page.dart`): list, add, change, delete, import by the family's region; a holiday is given to one school only where the school module offers schools (`holidaySchoolsSlot`), otherwise it is the whole family's. The Stundenplan's page shows the same block for one school. | always (holidays are core) |
| Home for trips | Family, Basic | the trips' home editor (the same as on Wetter und Karten), by coordinates without a place search | `trips` is on and the server has trips |
| Apps and automations (Siri keys) | Personal, under "Siri and assistants", Advanced, not on the wall | the keys of [12](12-mcp-and-assistants.md) | `assistants` is on |
| Konten der Kinder (`SettingsTile.pocketMoney`) | Pocket money, Basic | the children's accounts of [31](31-pocket-money.md) (`features/pocket_money/ui/pocket_money_page.dart`) | `pocket_money` is on, the server has `pocket-money` and the catalogue has its keys |

Importing Ferien for the whole family needs a server that announces `household-holidays` (migration `20261130130000_holidays_core.sql`: `api.household_holiday_import_preview`, `api.household_holiday_import`); on an older server the family's page offers no import and the Stundenplan's page imports for one school as before.

*Basic* shows the keys of `basicSettingKeys` (unchanged by the regrouping; `ambience.season`
added 2026-11-01, so Basic never shows holidays without the seasons) and the rows a family
needs. The holidays are not in that list: Basic shows the ones on by default in the family's
country and any the family changed (a switch never disappears under the finger); the others,
such as Orthodox Easter in Switzerland or Silvester anywhere, wait under Advanced; Account and security shows all its rows in Basic on a personal phone (sign-in, password,
two-factor, PIN, leaving, deleting: a parent looking for the password should not need Advanced).
A group's subtitle on the top page names only what its page shows in the current view. The
"Erweitert" chip in the app bar is the one switch; a Basic page that hides rows ends with one
quiet line that names it. On a bar too narrow for a group's title beside the chip, a title
that nearly fits is drawn a little smaller (down to four fifths: "Benachrichtigungen" keeps
its word on most phones); narrower than that, the page shows the group's short title
("Aufgaben" for "Aufgaben & Belohnungen", "Mitteilungen" for "Benachrichtigungen"). A group with
nothing to show in the current view, on an older server or on this kind of device has no tile.
A setting the app does not know follows its key's prefix into the matching group, or lands in
"Other settings" under Help and about; both only under Advanced. Keys the app does not read
(`unusedSettingKeys`) are not offered. The pages take a parent route and may leave out the
Basic/Advanced chip, so a shared device can show one group (Personal) on its own.

### Finding a setting

*Built 2026-11-28 (issue #299), FR-10.1.* Thirteen groups and two views answer "what is
there?"; they do not answer "where is the thing I am looking for?". The top page has a field,
*Einstellungen durchsuchen*. With a word in it the page lists what answers in place of the
groups:

- **What is searched**: every group that has a page on this device, and every row its page
  shows under Advanced, by title, by the heading it stands under, by its group and by its
  explanation, in that order of weight. The index is built from the same map and the same
  `visibleSections` as the pages (`features/settings/ui/settings_search.dart`), so what this
  device or person may not open (another device class, an older server, a non-guardian) is not
  found either, and a new setting is searchable the moment it is placed in a group.
- **Rows without a tile of their own** (the devices, the sign-in, the security, the server)
  are found by the heading they stand under and by the words on them (`settingsTileText`):
  "PIN" finds Security.
- **Advanced rows are found from Basic** and marked *Erweitert*. Choosing one switches this
  device to Advanced, the same kept choice as the chip (decided with the owner 2026-11-28: the
  search finds everything, and what it finds has to be there when the page opens).
- **The row is shown**: the group's page opens with `?row=` (a catalogue key, or the row's
  name), scrolls the row into view and tints it for a moment; where motion is off it is in
  view at once and the tint stays.
- A member's own page on a shared device has no field: it is one short page.

The same answers are part of the search over everything ([09](09-clients-and-ux.md#search)).

*On a family tablet or the kitchen wall* ([09](09-clients-and-ux.md#screens-by-register)) a
guardian sees all of this; a child, or an adult who is not a guardian, sees only the member-scope
`self_service` rows of Personal (`member.wusel`, `member.wusel_outfit`, `member.completion_sound`;
`SettingsEnv.ownOnly`), always as in Advanced; nobody acting means no settings.

## Fixed by design — not settings

Recorded so that nobody turns these into options:

- No negative points, no leaderboard and no comparison between siblings ([06](06-module-tasks.md)).
- Wusel is never sad, never speaks in a notification and never appears in a capture flow;
  outfits are never earned ([25](25-wusel.md)). No ritual creates a task, a streak or a
  "missed" state ([27](27-family-rituals.md#rules-every-ritual-follows)).
- The points ledger, the snapshot of points onto instances, and approval before a debit.
- The guardian PIN: 6 digits, a 15-minute window, and a lockout after 10 failures
  ([08](08-users-auth-permissions.md)).
- Enrolment codes are single use and expire after 10 minutes.
- The six presence states ([15](15-module-school-timetable.md#presence-states)) and the
  four assignment policies.
- The UI register belongs to the device, never to a screen width.
- DE/EN/FR/ES, with device regional variants accepted; German for any unsupported device
  language (NFR-14). A new family stores `de-DE`, `en-GB`, `fr-FR` or `es-ES`. Email language is
  not a household setting: it is selected once for the server installation. The week starts on
  Monday.
- The task materialiser's 14-day horizon.
