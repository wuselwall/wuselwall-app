// The reference household at a fixed moment, for the pictures of every combination of
// functions (issue #355): the same fake data behind every screen, rich enough that each
// module's part shows something when the module is on. Test data only.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/app/theme/appearance.dart';
import 'package:wuselwall/app/theme/ui_register.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/demo/demo_repositories.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/board/ui/board_presence.dart';
import 'package:wuselwall/features/calendar/application/calendar_providers.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/kid/application/child_view.dart';
import 'package:wuselwall/features/meals/application/meals_providers.dart';
import 'package:wuselwall/features/meals/domain/meal_models.dart';
import 'package:wuselwall/features/photos/data/photos_repository.dart';
import 'package:wuselwall/features/photos/domain/photo_models.dart';
import 'package:wuselwall/features/pocket_money/data/pocket_money_repository.dart';
import 'package:wuselwall/features/pocket_money/domain/pocket_money_models.dart';
import 'package:wuselwall/features/rituals/application/ritual_providers.dart';
import 'package:wuselwall/features/rituals/domain/table_question.dart';
import 'package:wuselwall/features/school/domain/school_models.dart';
import 'package:wuselwall/features/search/ui/search_page.dart';
import 'package:wuselwall/features/settings/application/settings_view.dart';
import 'package:wuselwall/features/settings/data/household_settings_repository.dart';
import 'package:wuselwall/features/settings/domain/household_setting.dart';
import 'package:wuselwall/features/shopping/ui/shopping_today.dart';
import 'package:wuselwall/features/today/domain/getting_started.dart';
import 'package:wuselwall/features/today/domain/notice.dart';
import 'package:wuselwall/features/trips/domain/trip_models.dart';

import 'fake_getting_started.dart';
import 'fake_meals.dart';
import 'fake_notices.dart';
import 'fake_photos.dart';
import 'fake_pocket_money.dart';
import 'fake_school.dart';
import 'fake_tasks.dart';
import 'fake_trips.dart';
import 'fakes.dart';

/// The moment of every picture: a Tuesday evening, inside the dinner window (the table
/// question is due) and before the wall's night.
final goldenNow = DateTime(2026, 10, 20, 18, 15);
final goldenToday = DateTime(2026, 10, 20);

/// The children: Anna is fourteen (the kid home's tabs), Lena eight (the simple view).
const anna = kidId;
const lena = 'p-lena';

final members = [
  Member(
    id: guardianId,
    displayName: 'Papa',
    color: const Color(0xFF2E7D6B),
    role: Role.guardian,
    active: true,
    birthday: DateTime(1985, 3, 14),
  ),
  Member(
    id: anna,
    displayName: 'Anna',
    color: const Color(0xFFFF8800),
    role: Role.member,
    active: true,
    isChild: true,
    hasAccount: false,
    birthday: DateTime(2012, 4, 12),
  ),
  Member(
    id: lena,
    displayName: 'Lena',
    color: const Color(0xFF1D4E89),
    role: Role.member,
    active: true,
    isChild: true,
    hasAccount: false,
    birthday: DateTime(2018, 5, 2),
  ),
];

String ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

Occurrence _event(
  String id,
  String title,
  DateTime day, {
  int? hour,
  int minute = 0,
  int minutes = 60,
  List<String> who = const [],
  bool countdown = false,
  String? tripId,
  int endDays = 0,
  String? iconKey,
}) {
  final allDay = hour == null;
  final start = DateTime(day.year, day.month, day.day, hour ?? 0, minute);
  final end = allDay
      ? DateTime(day.year, day.month, day.day + endDays + 1)
      : start.add(Duration(minutes: minutes));
  final lastDay = DateTime(day.year, day.month, day.day + endDays);
  return Occurrence(
    id: 'o-$id',
    eventId: 'e-$id',
    calendarId: 'c',
    title: title,
    kind: EventKind.appointment,
    status: EventStatus.confirmed,
    importance: Importance.normal,
    allDay: allDay,
    start: start,
    end: end,
    localStartDate: day,
    localEndDate: lastDay,
    localStarts: allDay ? null : TimeOfDay(hour: hour, minute: minute),
    localEnds: allDay ? null : TimeOfDay.fromDateTime(end),
    attendeeIds: who,
    countdown: countdown,
    tripId: tripId,
    iconKey: iconKey,
  );
}

/// The calendar of the household: today's appointments, one tomorrow, a countdown
/// (rituals) and the entry of a fixed trip (trips).
List<Occurrence> calendarOccurrences() => [
  _event(
    'abend',
    'Elternabend',
    goldenToday,
    hour: 19,
    minute: 30,
    minutes: 90,
    who: const [guardianId],
  ),
  _event(
    'schwimmen',
    'Schwimmtraining',
    goldenToday,
    hour: 20,
    minute: 0,
    minutes: 45,
    who: const [anna, lena],
  ),
  _event(
    'zahnarzt',
    'Zahnarzt',
    goldenToday.add(const Duration(days: 1)),
    hour: 8,
    minute: 15,
    minutes: 30,
    who: const [lena],
  ),
  _event(
    'zirkus',
    'Zirkusbesuch',
    goldenToday.add(const Duration(days: 4)),
    countdown: true,
    who: const [guardianId, anna, lena],
    iconKey: 'circus',
  ),
  _event(
    'sardinien',
    'Sardinien',
    DateTime(2026, 11, 7),
    endDays: 8,
    tripId: 't1',
    who: const [guardianId, anna, lena],
  ),
];

/// A fixed trip within 30 days: its card is the trips' part of Today.
final sardinia = Trip(
  id: 't1',
  title: 'Sardinien',
  stage: TripStage.fixed,
  startsOn: DateTime(2026, 11, 7),
  endsOn: DateTime(2026, 11, 15),
  eventId: 'e-sardinien',
  memberIds: const [guardianId, anna, lena],
  currency: 'EUR',
);

/// The household's chores: one for Papa, one for each child, and Anna's ticked chore
/// that waits for Papa's check (the tasks' card on Today).
FakeTasksApi tasks() => FakeTasksApi(
  tables: {
    'task_instances': [
      instanceRow(
        id: 't-muell',
        title: 'Müll rausbringen',
        assignee: guardianId,
        dueOn: ymd(goldenToday),
        points: 2,
      ),
      instanceRow(
        id: 't-zimmer',
        title: 'Zimmer aufräumen',
        assignee: anna,
        status: 'done',
        verification: true,
        completedBy: anna,
        dueOn: ymd(goldenToday),
      ),
      instanceRow(
        id: 't-tisch',
        title: 'Tisch decken',
        assignee: anna,
        dueOn: ymd(goldenToday),
        points: 2,
      ),
      instanceRow(
        id: 't-blumen',
        title: 'Blumen gießen',
        assignee: lena,
        dueOn: ymd(goldenToday),
        points: 1,
      ),
    ],
    'task_definitions': [definitionRow(id: 'd1', title: 'Wusel füttern')],
    'point_balances': [
      {'profile_id': guardianId, 'balance': 0},
      {'profile_id': anna, 'balance': 12},
      {'profile_id': lena, 'balance': 7},
    ],
    'rewards': [
      {
        'id': 'r1',
        'title': 'Wusel-Plüschtier',
        'cost_points': 5,
        'requires_approval': true,
        'is_active': true,
      },
    ],
  },
);

/// A warm meal today, and a recipe the search finds.
FakeMealsRepository meals() => FakeMealsRepository(
  entries: [
    MealEntry(
      id: 'm-warm',
      onDate: goldenToday,
      slot: warmSlotOf(goldenToday, const []),
      title: 'Kartoffelsuppe',
    ),
  ],
  recipes: const [
    Recipe(id: 'rc1', title: 'Wusel-Waffeln', servingsDefault: 4),
  ],
);

/// Ferien around the next weekend: core, in the month view whatever is switched off.
final ferien = HolidayRecord(
  id: 'h-ferien',
  name: 'Herbstferien',
  startsOn: DateTime(2026, 10, 26),
  endsOn: DateTime(2026, 11, 6),
);

/// A school with a timetable for each child (the Stundenplan).
SchoolData schoolData() {
  final base = referenceSchoolData(holidays: [ferien]);
  final laterLessons = [
    for (final l in base.lessons)
      LessonRecord.fromJson({
        'id': '${l.id}-lena',
        'timetable_id': 'tt-lena',
        'weekday': l.weekday,
        'period_index': l.periodIndex,
        'starts_at': null,
        'ends_at': null,
        'subject_id': l.subjectId,
        'kind': 'lesson',
        'title': null,
        'teacher': null,
        'room': l.room,
        'week_parity': 'all',
        'is_notable': false,
        'note': null,
      }),
  ];
  return SchoolData(
    schools: base.schools,
    periods: base.periods,
    terms: base.terms,
    subjects: base.subjects,
    timetables: [
      ...base.timetables,
      TimetableRecord.fromJson({
        'id': 'tt-lena',
        'profile_id': lena,
        'school_id': base.schools.first.id,
        'term_id': base.terms.first.id,
        'class_label': '2a',
        'week_cycle': 'weekly',
        'valid_from': '2026-08-01',
        'valid_to': null,
      }),
    ],
    lessons: [...base.lessons, ...laterLessons],
    exceptions: base.exceptions,
    holidays: base.holidays,
  );
}

/// The school's week as `school-week` answers it: the fake gives the days of Anna only,
/// Lena has the same ones with her own timetable.
class WorldSchoolRepository extends FakeSchoolRepository {
  WorldSchoolRepository({super.data});

  @override
  Future<Result<SchoolWeek>> week({
    required DateTime from,
    required DateTime to,
  }) async {
    final result = await super.week(from: from, to: to);
    final week = result.valueOrNull;
    if (week == null) return result;
    return Ok(
      SchoolWeek(
        timetables: [
          ...week.timetables,
          for (final t in week.timetables)
            if (t.memberId == anna)
              BoardTimetable(
                memberId: lena,
                periods: t.periods,
                classLabel: '2a',
                schoolName: t.schoolName,
              ),
        ],
        days: [
          ...week.days,
          for (final d in week.days)
            if (d.day.memberId == anna)
              SchoolWeekDay(
                date: d.date,
                day: SchoolDay(
                  memberId: lena,
                  lessons: d.day.lessons,
                  starts: d.day.starts,
                  ends: d.day.ends,
                  notable: d.day.notable,
                ),
              ),
        ],
        pack: week.pack,
      ),
    );
  }
}

/// The notices of Today: a join (core) and a shopping trip another adult started.
final notices = [
  AppNotice(
    key: 'join:7',
    kind: NoticeKind.join,
    name: 'Julia',
    at: DateTime(2026, 10, 20, 8),
  ),
  AppNotice(
    key: 'shopping:run-1',
    kind: NoticeKind.shopping,
    name: 'Mama',
    listId: 'l1',
    listName: 'Baumarkt',
    at: DateTime(2026, 10, 20, 8, 30),
  ),
];

/// Pocket money's notices (specs/31): Anna's open request for the adults, and Papa's
/// answer to an earlier one of Lena's for Lena.
final moneyNotices = [
  AppNotice(
    key: 'money_request:q-anna',
    kind: NoticeKind.moneyRequest,
    name: 'Anna',
    profileId: anna,
    at: DateTime(2026, 10, 20, 17, 40),
    data: const {
      'request_id': 'q-anna',
      'amount_minor': 1200,
      'currency': 'EUR',
      'note': 'Kino',
    },
  ),
  AppNotice(
    key: 'money_decided:q-lena',
    kind: NoticeKind.moneyDecided,
    name: 'Papa',
    profileId: guardianId,
    at: DateTime(2026, 10, 20, 16),
    data: const {
      'request_id': 'q-lena',
      'status': 'approved',
      'amount_minor': 500,
      'currency': 'EUR',
      'reason': null,
    },
  ),
];

/// The notices as the server answers them per person: a request reaches the adults, an
/// answer only the child it is for (Lena's here).
class WorldNoticesRepository extends FakeNoticesRepository {
  WorldNoticesRepository(super.notices);

  @override
  Future<Result<List<AppNotice>>> notices({required String actor}) async {
    final all = (await super.notices(actor: actor)).valueOrNull ?? const [];
    final child = actor == anna || actor == lena;
    return Ok([
      for (final n in all)
        if (switch (n.kind) {
          NoticeKind.moneyRequest => !child,
          NoticeKind.moneyDecided => actor == lena,
          _ => true,
        })
          n,
    ]);
  }
}

/// The family's photo library (specs/32): connected, with one picture taken on this day
/// two years ago. The server answers nothing for a family that has the photos off
/// (ADR-024), so [on] false has no source.
FakePhotosRepository photos({bool on = true}) => FakePhotosRepository(
  sources: [if (on) immichConnected],
  memorySets: [
    if (on)
      PhotoSet(
        id: 'years-2',
        yearsAgo: 2,
        photos: [
          photo(
            'memory',
            DateTime(goldenNow.year - 2, goldenNow.month, goldenNow.day, 15),
          ),
        ],
      ),
  ],
  picture: skyPng(),
);

/// The children's accounts (specs/31), in euros: Anna has 35.50 with 5 every Saturday,
/// saves for inline skates and has asked for 12 for the cinema; Lena has 12.50 with 2
/// every Saturday and saves for a paint box. The server keeps none of it for a family
/// that has pocket money off (ADR-024), so [on] false answers no account.
FakePocketMoneyRepository pocketMoney({bool on = true}) =>
    FakePocketMoneyRepository(
      children: const {anna, lena},
      accounts: {
        if (on) ...{
          anna: MoneyAccount(
            profileId: anna,
            balanceMinor: 3550,
            currency: 'EUR',
            rule: AllowanceRule(
              id: 'r-anna',
              amountMinor: 500,
              cadence: MoneyCadence.weekly,
              weekday: DateTime.saturday,
              startsOn: DateTime(2026, 9, 5),
              nextOn: DateTime(2026, 10, 24),
            ),
            goal: const SavingsGoal(
              id: 'g-anna',
              title: 'Inlineskates',
              iconKey: 'skating',
              priceMinor: 6000,
              progressPermille: 591,
              remainingMinor: 2450,
            ),
            request: MoneyRequest(
              id: 'q-anna',
              amountMinor: 1200,
              note: 'Kino',
              requestedAt: DateTime(2026, 10, 20, 17, 40),
            ),
          ),
          lena: MoneyAccount(
            profileId: lena,
            balanceMinor: 1250,
            currency: 'EUR',
            rule: AllowanceRule(
              id: 'r-lena',
              amountMinor: 200,
              cadence: MoneyCadence.weekly,
              weekday: DateTime.saturday,
              startsOn: DateTime(2026, 9, 5),
              nextOn: DateTime(2026, 10, 24),
            ),
            goal: const SavingsGoal(
              id: 'g-lena',
              title: 'Malkasten',
              iconKey: 'art',
              priceMinor: 1800,
              progressPermille: 694,
              remainingMinor: 550,
            ),
          ),
        },
      },
    );

/// The getting-started card: a core step and the Stundenplan's.
const gettingStarted = [
  GettingStartedItem(item: StartItem.wallDisplay, done: false),
  GettingStartedItem(item: StartItem.school, done: false),
];

/// The demo's setting catalogue with both switches for children on, so the kid register
/// offers what each module has for them.
class WorldSettings implements HouseholdSettingsRepository {
  @override
  Future<Result<List<SettingEntry>>> all() async => Ok([
    for (final e in demoSettingCatalogue())
      if (e.key == kidShoppingKey || e.key == kidCalendarKey)
        SettingEntry(
          key: e.key,
          scope: e.scope,
          type: e.type,
          constraints: e.constraints,
          selfService: e.selfService,
          defaultValue: e.defaultValue,
          value: true,
          isDefault: false,
        )
      else
        e,
  ]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// This week's board of the wall: an appointment today, a warm meal every day, two open
/// chores, 17 things on the list, and the children's school days (the timetable).
///
/// The server leaves out what a module that is off owns (ADR-024): the meals, the school
/// days and timetables, the open chores and the shopping count, so [switches] decide
/// what the board carries.
WeekBoard board([Map<String, bool> switches = const {}]) {
  bool on(String id) => switches[id] ?? true;
  final monday = goldenToday.subtract(Duration(days: goldenToday.weekday - 1));
  Map<String, Object?> lesson(
    int period,
    String starts,
    String ends,
    String subject,
    String short,
    String tint,
  ) => {
    'period': period,
    'starts': starts,
    'ends': ends,
    'subject': subject,
    'short': short,
    'room': 'R$period',
    'tint': tint,
    'status': 'normal',
    'note': null,
  };
  Map<String, Object?> schoolDay(String member) => {
    'member_id': member,
    'starts': '08:00',
    'ends': '11:45',
    'notable': <String>[],
    'care_until': null,
    'care_label': null,
    'free': null,
    'holiday_name': null,
    'lessons': [
      lesson(1, '08:00', '08:45', 'Mathematik', 'Ma', 'blue'),
      lesson(2, '08:45', '09:30', 'Deutsch', 'De', 'rose'),
      lesson(3, '09:45', '10:30', 'Sport', 'Sp', 'leaf'),
    ],
  };
  return WeekBoard.fromJson({
    'week_start': ymd(monday),
    'today': ymd(goldenToday),
    'generated_at': goldenNow.toUtc().toIso8601String(),
    'settings': {
      'day_parts': ['12:00', '17:00'],
      'member_label': 'name',
    },
    'members': [
      {
        'id': guardianId,
        'display_name': 'Papa',
        'color': '#2E7D6B',
        'kind': 'adult',
        'baseline': {'state': 'home_office', 'label': 'zu Hause'},
      },
      {'id': anna, 'display_name': 'Anna', 'color': '#FF8800', 'kind': 'child'},
      {'id': lena, 'display_name': 'Lena', 'color': '#1D4E89', 'kind': 'child'},
    ],
    'presence': <Object>[],
    'timetables': [
      for (final member in [anna, lena])
        if (on('school'))
          {
            'member_id': member,
            'class_label': member == anna ? '8b' : '2a',
            'school_name': 'Grundschule Lindenhof',
            'periods': [
              {
                'index': 1,
                'starts': '08:00',
                'ends': '08:45',
                'kind': 'lesson',
              },
              {
                'index': 2,
                'starts': '08:45',
                'ends': '09:30',
                'kind': 'lesson',
              },
              {
                'index': 3,
                'starts': '09:45',
                'ends': '10:30',
                'kind': 'lesson',
              },
            ],
          },
    ],
    'days': [
      for (var i = 0; i < 7; i++)
        {
          'date': ymd(monday.add(Duration(days: i))),
          'events': [
            if (monday.add(Duration(days: i)) == goldenToday) ...[
              {
                'id': 'abend',
                'title': 'Elternabend',
                'location': 'Aula',
                'starts': '19:30',
                'ends': '21:00',
                'attendee_ids': [guardianId],
                'key': true,
                'tentative': false,
              },
              {
                'id': 'schwimmen',
                'title': 'Schwimmtraining',
                'location': null,
                'starts': '20:00',
                'ends': '20:45',
                'attendee_ids': [anna, lena],
                'key': false,
                'tentative': false,
              },
            ],
          ],
          'busy_until': <Object>[],
          'school': [
            if (on('school') && i < 5) schoolDay(anna),
            if (on('school') && i < 5) schoolDay(lena),
          ],
          'meal': !on('meals')
              ? null
              : {
                  'slot': 'dinner',
                  'time': '18:30',
                  'title': [
                    'Suppe',
                    'Nudeln',
                    'Pizza',
                    'Reis',
                    'Fisch',
                    'Pfannkuchen',
                    'Braten',
                  ][i],
                  'cook_id': guardianId,
                  'eating': [guardianId, anna, lena],
                  'guests': 0,
                },
        },
    ],
    'open_tasks': [
      if (on('tasks')) ...[
        {'member_id': anna, 'count': 2},
        {'member_id': lena, 'count': 1},
      ],
    ],
    'shopping_count': on('shopping') ? 17 : 0,
  });
}

DeviceInfo kidTablet() =>
    device(deviceClass: DeviceClass.shared, register: UiRegister.kid);

DeviceInfo wallDevice() =>
    device(deviceClass: DeviceClass.kiosk, register: UiRegister.kiosk);

/// The app on [current] for the reference household, with the family's [switches], at
/// [goldenNow], without motion, in [locale] and [dark] or light.
Future<ProviderContainer> pumpWorld(
  WidgetTester t, {
  required Map<String, bool> switches,
  DeviceInfo? current,
  Size size = const Size(390, 844),
  Locale locale = const Locale('de'),
  bool dark = false,
  SettingsView settingsView = SettingsView.advanced,
  List<Override> extra = const [],

  /// How long to wait on the real clock for assets that load on a real thread; none by
  /// default (the table questions' decks are overridden, the pictures are decoded by the
  /// golden helper).
  Duration assets = Duration.zero,
}) async {
  // A module that is off has no data for the device: the server's module guard answers
  // nothing for its tables (ADR-024), so the fakes are empty for it.
  bool on(String id) => switches[id] ?? true;
  final container = await pumpApp(
    t,
    size: size,
    locale: locale,
    overrides: [
      ...baseOverrides(
        identity: FakeIdentityRepository(
          current: current ?? device(),
          members: members,
        ),
        shopping: FakeShoppingRepository([
          if (on('shopping')) ...[
            item('i1', 'Wusel-Eis'),
            item('i2', 'Milch'),
            item('i3', 'Brot'),
          ],
        ]),
        trips: FakeTripsRepository(trips: [if (on('trips')) sardinia]),
        settingsView: settingsView,
        appearance: MemoryAppearanceStore(
          dark ? ThemeMode.dark : ThemeMode.light,
        ),
        now: goldenNow,
      ),
      householdSettingsRepositoryProvider.overrideWithValue(WorldSettings()),
      moduleSwitchesProvider.overrideWithValue(switches),
      defaultShoppingOpenProvider.overrideWithValue(3),
      eventSearchProvider.overrideWith(
        (ref, query) async =>
            EventSearchResult(upcoming: [calendarOccurrences().first]),
      ),
      // The bundled decks of the table questions, read from the file. Through the asset
      // bundle only the first test of a process would get them: a later test awaits the
      // bundle's cached future, which belongs to the finished test's clock and never
      // completes, so the same picture would differ with the order of the tests.
      bundledDeckProvider.overrideWith(
        (ref, lang) => parseDeck(
          File('assets/table_questions/$lang.json').readAsStringSync(),
        ),
      ),
      // The fake answers what the server keeps; whether a reader asks at all is the
      // app's own decision (`pocketMoneyOnProvider`), as without the fake.
      pocketMoneyRepositoryProvider.overrideWith(
        (ref) => ref.watch(pocketMoneyOnProvider)
            ? pocketMoney(on: on(pocketMoneyModuleId))
            : SwitchedOffPocketMoneyRepository(FakeTasksApi()),
      ),
      photosRepositoryProvider.overrideWithValue(
        photos(on: on(photosModuleId)),
      ),
      ...extra,
    ],
    calendar: FakeCalendarRepository(calendarOccurrences(), {
      'e-sardinien': CalendarEvent(
        id: 'e-sardinien',
        title: 'Sardinien',
        kind: EventKind.appointment,
        isAllDay: true,
        startDate: DateTime(2026, 11, 7),
        endDate: DateTime(2026, 11, 16),
        tripId: 't1',
      ),
    }),
    tasks: on('tasks') ? tasks() : FakeTasksApi(),
    meals: on('meals') ? meals() : FakeMealsRepository(),
    school: WorldSchoolRepository(
      data: on('school') ? schoolData() : SchoolData.none(holidays: [ferien]),
    ),
    notices: WorldNoticesRepository([
      ...notices,
      if (on(pocketMoneyModuleId)) ...moneyNotices,
    ]),
    gettingStarted: FakeGettingStartedRepository(gettingStarted),
    board: FakeBoardRepository(board(switches)),
  );
  // Bundled assets (the table questions' decks) load on a real thread: give them the
  // time, then draw what they bring.
  if (assets > Duration.zero) {
    await t.runAsync(() => Future<void>.delayed(assets));
  }
  await t.pumpAndSettle();
  return container;
}

/// Loads the app's own fonts and the Material icons, so the pictures show the text the
/// way a family reads it instead of the test engine's blocks (Ahem).
Future<void> loadGoldenFonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(rootBundle.load('assets/fonts/$file'));
    }
    await loader.load();
  }

  await load('AtkinsonHyperlegibleNext', [
    'AtkinsonHyperlegibleNext-Regular.ttf',
    'AtkinsonHyperlegibleNext-SemiBold.ttf',
    'AtkinsonHyperlegibleNext-Bold.ttf',
    'AtkinsonHyperlegibleNext-ExtraBold.ttf',
  ]);
  // The icons: the font the app bundles with `uses-material-design`.
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
  await load('BarlowSemiCondensed', [
    'BarlowSemiCondensed-Medium.ttf',
    'BarlowSemiCondensed-SemiBold.ttf',
    'BarlowSemiCondensed-Bold.ttf',
  ]);
}

/// Opens [location] in the running app.
Future<void> goTo(
  WidgetTester t,
  ProviderContainer c,
  String location, {
  Object? extra,
}) async {
  c.read(routerProvider).go(location, extra: extra);
  await t.pumpAndSettle();
}

/// Chooses [who] on the kids' tablet.
Future<void> chooseChild(WidgetTester t, String who) async {
  final picker = find.byKey(ValueKey('kid-pick-$who'));
  await t.ensureVisible(picker);
  await t.tap(picker);
  await t.pumpAndSettle();
}

/// Taps a child's name in the wall's presence rows and lets the detail open.
Future<void> openWallChild(WidgetTester t, String name) async {
  await t.tap(
    find.descendant(of: find.byType(PresenceRows), matching: find.text(name)),
  );
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
  await t.pumpAndSettle();
}

/// Opens the search from the adult home and types [text].
Future<void> searchFor(WidgetTester t, String text) async {
  await t.tap(find.byKey(const ValueKey('home-search')));
  await t.pumpAndSettle();
  await t.enterText(
    find.descendant(
      of: find.byKey(const ValueKey('search-field')),
      matching: find.byType(TextField),
    ),
    text,
  );
  await t.pump();
  await t.pump(searchDebounce);
  await t.pumpAndSettle();
}
