// The shells together (ADR-024): with every module switched off by the family, each
// register builds and shows only what is core; with every module on, each shell shows a
// part of each module. The six shell_*_modules_test.dart files check one shell at a time
// (each module off alone, markers in every slot); this file runs the whole app.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/app/theme/ui_register.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/demo/demo_repositories.dart';
import 'package:wuselwall/features/birthdays/ui/birthday_today_card.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/board/ui/board_footer.dart';
import 'package:wuselwall/features/board/ui/board_header.dart';
import 'package:wuselwall/features/board/ui/board_presence.dart';
import 'package:wuselwall/features/calendar/application/calendar_providers.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/home/application/home_tab.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/kid/application/child_view.dart';
import 'package:wuselwall/features/kid/ui/kid_home.dart';
import 'package:wuselwall/features/kid/ui/kid_simple_home.dart';
import 'package:wuselwall/features/meals/application/meals_providers.dart';
import 'package:wuselwall/features/meals/domain/meal_models.dart';
import 'package:wuselwall/features/meals/ui/board_meal_row.dart';
import 'package:wuselwall/features/region/domain/holiday_models.dart';
import 'package:wuselwall/features/rituals/ui/countdown_widgets.dart';
import 'package:wuselwall/features/rituals/ui/ritual_cards.dart';
import 'package:wuselwall/features/school/ui/kid_school.dart';
import 'package:wuselwall/features/search/ui/search_page.dart';
import 'package:wuselwall/features/settings/application/settings_view.dart';
import 'package:wuselwall/features/settings/data/household_settings_repository.dart';
import 'package:wuselwall/features/settings/domain/household_setting.dart';
import 'package:wuselwall/features/shopping/ui/shopping_today.dart';
import 'package:wuselwall/features/shopping/ui/wall_shopping.dart';
import 'package:wuselwall/features/tasks/ui/approvals_card.dart';
import 'package:wuselwall/features/tasks/ui/board_open_tasks.dart';
import 'package:wuselwall/features/tasks/ui/kid_chores.dart';
import 'package:wuselwall/features/today/domain/getting_started.dart';
import 'package:wuselwall/features/today/domain/notice.dart';
import 'package:wuselwall/features/today/ui/getting_started_card.dart';
import 'package:wuselwall/features/today/ui/today_page.dart';
import 'package:wuselwall/features/trips/ui/trip_today_card.dart';

import 'support/fake_getting_started.dart';
import 'support/fake_meals.dart';
import 'support/fake_notices.dart';
import 'support/fake_school.dart';
import 'support/fake_tasks.dart';
import 'support/fake_trips.dart';
import 'support/fakes.dart';

final _de = lookupAppLocalizations(const Locale('de'));

/// Every module switched off by the family; the empty map is every module on.
final _allOff = {for (final m in familyModules) m.id: false};
const _allOn = <String, bool>{};

final _now = testNow();
final _today = DateTime(_now.year, _now.month, _now.day);

const _lena = 'p-lena';

/// Papa has his birthday today ([birthday]); Anna is thirteen (the kid home's tabs),
/// Lena eight (the simple view).
List<Member> _members({bool birthday = true}) => [
  Member(
    id: guardianId,
    displayName: 'Papa',
    color: const Color(0xFF2E7D6B),
    role: Role.guardian,
    active: true,
    birthday: DateTime(1985, _today.month, _today.day + (birthday ? 0 : 3)),
  ),
  ...testMembers.where((m) => m.id != guardianId),
  Member(
    id: _lena,
    displayName: 'Lena',
    color: const Color(0xFF1D4E89),
    role: Role.member,
    active: true,
    isChild: true,
    hasAccount: false,
    birthday: youngChildBirthday(),
  ),
];

String _ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// An appointment of the whole family today at 23:00, still to come whatever the time.
Occurrence _zahnarzt() => Occurrence(
  id: 'o-zahnarzt',
  eventId: 'e-zahnarzt',
  calendarId: 'c',
  title: 'Zahnarzt',
  kind: EventKind.appointment,
  status: EventStatus.confirmed,
  importance: Importance.normal,
  allDay: false,
  start: DateTime(_today.year, _today.month, _today.day, 23),
  end: DateTime(_today.year, _today.month, _today.day, 23, 30),
  localStartDate: _today,
  localEndDate: _today,
  localStarts: const TimeOfDay(hour: 23, minute: 0),
  localEnds: const TimeOfDay(hour: 23, minute: 30),
  attendeeIds: const [guardianId, kidId, _lena],
);

/// Ferien around today: core, in the month view whatever is switched off.
final _ferien = HolidayRecord(
  id: 'h-ferien',
  name: 'Herbstferien',
  startsOn: _today.subtract(const Duration(days: 1)),
  endsOn: _today.add(const Duration(days: 1)),
);

final _joined = AppNotice(
  key: 'join:7',
  kind: NoticeKind.join,
  name: 'Julia',
  at: _today.add(const Duration(hours: 8)),
);

/// A chore of the guardian today and a ticked chore of Anna that waits for a check; a
/// chore and a reward the search finds.
FakeTasksApi _tasks() => FakeTasksApi(
  tables: {
    'task_instances': [
      instanceRow(
        id: 't-muell',
        title: 'Müll rausbringen',
        assignee: guardianId,
        dueOn: _ymd(_today),
        points: 2,
      ),
      instanceRow(
        id: 't-zimmer',
        title: 'Zimmer aufräumen',
        assignee: kidId,
        status: 'done',
        verification: true,
        completedBy: kidId,
      ),
    ],
    'task_definitions': [definitionRow(id: 'd1', title: 'Wusel füttern')],
  },
);

FakeMealsRepository _meals() => FakeMealsRepository(
  entries: [
    MealEntry(
      id: 'm-warm',
      onDate: _today,
      slot: warmSlotOf(_today, const []),
      title: 'Kartoffelsuppe',
    ),
  ],
  recipes: const [
    Recipe(id: 'rc1', title: 'Wusel-Waffeln', servingsDefault: 4),
  ],
);

/// The demo's catalogue with both switches for children on, so the kid register offers
/// what each module has for them.
class _Settings implements HouseholdSettingsRepository {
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

/// The month view, chosen by hand: the viewport never replaces it.
class _Month extends CalendarViewNotifier {
  @override
  CalendarView build() =>
      CalendarView(mode: CalendarMode.month, anchor: _today);

  @override
  void setResponsiveMode(CalendarMode mode) {}
}

ProviderContainer? _running;

/// A test of the whole app: it is taken down at the end, timers and all.
void _test(String name, Future<void> Function(WidgetTester t) body) {
  testWidgets(name, (t) async {
    await body(t);
    expect(t.takeException(), isNull);
    final container = _running;
    if (container != null) await unmountApp(t, container);
    _running = null;
  });
}

/// The app on [current] for the reference household with something of every module,
/// with the family's [switches].
Future<ProviderContainer> _app(
  WidgetTester t, {
  required Map<String, bool> switches,
  DeviceInfo? current,
  Size size = const Size(390, 2400),
  Locale locale = const Locale('de'),
  bool month = false,
  WeekBoard? board,
  bool birthday = true,
  List<Override> extra = const [],
}) async {
  final container = await pumpApp(
    t,
    size: size,
    locale: locale,
    overrides: [
      ...baseOverrides(
        identity: FakeIdentityRepository(
          current: current ?? device(),
          members: _members(birthday: birthday),
        ),
        shopping: FakeShoppingRepository([item('i1', 'Wusel-Eis')]),
        trips: FakeTripsRepository(),
        settingsView: SettingsView.advanced,
      ),
      householdSettingsRepositoryProvider.overrideWithValue(_Settings()),
      moduleSwitchesProvider.overrideWithValue(switches),
      defaultShoppingOpenProvider.overrideWithValue(3),
      eventSearchProvider.overrideWith(
        (ref, query) async => EventSearchResult(upcoming: [_zahnarzt()]),
      ),
      if (month) calendarViewProvider.overrideWith(_Month.new),
      ...extra,
    ],
    calendar: FakeCalendarRepository([_zahnarzt()]),
    tasks: _tasks(),
    meals: _meals(),
    school: FakeSchoolRepository(
      data: referenceSchoolData(holidays: [_ferien]),
    ),
    notices: FakeNoticesRepository([_joined]),
    gettingStarted: FakeGettingStartedRepository(const [
      GettingStartedItem(item: StartItem.wallDisplay, done: false),
      GettingStartedItem(item: StartItem.school, done: false),
    ]),
    board: board == null ? null : FakeBoardRepository(board),
  );
  _running = container;
  return container;
}

Finder _onToday(Finder f) =>
    find.descendant(of: find.byType(TodayPage), matching: f);

/// The labels of the adult home's destinations, on the bar or the rail.
List<String> _destinations(WidgetTester t) {
  final rail = find.byType(NavigationRail);
  if (rail.evaluate().isNotEmpty) {
    return [
      for (final d in t.widget<NavigationRail>(rail).destinations)
        (d.label as Text).data ?? '',
    ];
  }
  return [
    for (final d in t.widgetList<NavigationDestination>(
      find.byType(NavigationDestination),
    ))
      d.label,
  ];
}

/// Each module's part of Today.
final _todayParts = <String, Finder Function()>{
  'tasks': () => _onToday(find.byType(ApprovalsCard)),
  'meals': () => _onToday(find.text(_de.todayMealTitle)),
  'shopping': () => _onToday(find.text(_de.todayShoppingTitle)),
  'trips': () => _onToday(find.byType(TripTodayCard)),
  'rituals': () => _onToday(find.byType(RitualCards)),
};

/// Today's own parts: the notice, getting started, the appointments and, on a
/// birthday, the birthday card.
void _expectTodayCore() {
  expect(_onToday(find.text(_de.todayNoticeJoined('Julia'))), findsOneWidget);
  expect(_onToday(find.byType(GettingStartedCard)), findsOneWidget);
  expect(_onToday(find.text(_de.todayStartWallDisplay)), findsOneWidget);
  expect(_onToday(find.text(_de.todayAgendaTitle)), findsOneWidget);
  expect(_onToday(find.text('Zahnarzt')), findsOneWidget);
  expect(_onToday(find.byType(BirthdayTodayCard)), findsOneWidget);
  expect(_onToday(find.text(_de.wuselFactBirthday('Papa'))), findsOneWidget);
}

Future<void> _go(WidgetTester t, ProviderContainer c, String location) async {
  c.read(routerProvider).go(location);
  await t.pumpAndSettle();
}

Finder _key(String key) => find.byKey(ValueKey(key), skipOffstage: false);

Future<void> _search(WidgetTester t, String text) async {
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

Finder _section(String name) => find.byKey(ValueKey('search-section-$name'));

Future<void> _choose(WidgetTester t, String who) async {
  final picker = find.byKey(ValueKey('kid-pick-$who'));
  await t.ensureVisible(picker);
  await t.tap(picker);
  await t.pumpAndSettle();
}

DeviceInfo _kidTablet() =>
    device(deviceClass: DeviceClass.shared, register: UiRegister.kid);

DeviceInfo _wall() =>
    device(deviceClass: DeviceClass.kiosk, register: UiRegister.kiosk);

/// This week's board of the wall: the appointment today, a warm meal every day, two
/// open chores and 17 things on the list.
WeekBoard _board() {
  final monday = _today.subtract(Duration(days: _today.weekday - 1));
  return WeekBoard.fromJson({
    'week_start': _ymd(monday),
    'today': _ymd(_today),
    'generated_at': _now.toUtc().toIso8601String(),
    'members': [
      {
        'id': guardianId,
        'display_name': 'Papa',
        'color': '#2E7D6B',
        'kind': 'adult',
      },
      {
        'id': kidId,
        'display_name': 'Anna',
        'color': '#FF8800',
        'kind': 'child',
      },
      {
        'id': _lena,
        'display_name': 'Lena',
        'color': '#1D4E89',
        'kind': 'child',
      },
    ],
    'presence': <Object>[],
    'timetables': <Object>[],
    'days': [
      for (var i = 0; i < 7; i++)
        {
          'date': _ymd(monday.add(Duration(days: i))),
          'events': [
            if (monday.add(Duration(days: i)) == _today)
              {
                'id': 'zahnarzt',
                'title': 'Zahnarzt',
                'starts': '23:00',
                'ends': '23:30',
                'attendee_ids': [guardianId, kidId, _lena],
                'key': true,
                'tentative': false,
              },
          ],
          'busy_until': <Object>[],
          'school': <Object>[],
          'meal': {
            'slot': 'dinner',
            'time': '18:30',
            'title': 'Suppe $i',
            'cook_id': guardianId,
            'eating': [guardianId, kidId, _lena],
            'guests': 0,
          },
        },
    ],
    'open_tasks': [
      {'member_id': kidId, 'count': 2},
    ],
    'shopping_count': 17,
  });
}

/// The wall's parts of the modules.
final _wallParts = <String, Finder Function()>{
  'tasks': () => find.byType(BoardOpenTasksTile),
  'shopping': () => find.byType(BoardShoppingTile),
  'meals': () => find.byType(MealRow),
  'rituals': () => find.byType(BoardCountdowns),
};

void main() {
  group('with every module off', () {
    for (final (name, size) in [
      ('on a phone', const Size(390, 2400)),
      ('with the rail', const Size(1000, 1600)),
    ]) {
      _test(
        'the adult home $name: Today and the calendar, Today\'s own parts',
        (t) async {
          await _app(t, switches: _allOff, size: size);
          expect(_destinations(t), [_de.todayTitle, _de.calendarTitle]);
          _expectTodayCore();
          // The Stundenplan's step leads to a page that is not there.
          expect(_onToday(find.text(_de.todayStartSchool)), findsNothing);
          for (final MapEntry(key: id, value: part) in _todayParts.entries) {
            expect(part(), findsNothing, reason: id);
          }
        },
      );
    }

    _test('the calendar shows the Ferien in the month, and no module button', (
      t,
    ) async {
      await _app(
        t,
        switches: _allOff,
        size: const Size(1000, 1600),
        month: true,
      );
      await openTab(t, _de.calendarTitle);
      expect(_key('month-ferien-band'), findsWidgets);
      expect(_key('calendar-trips'), findsNothing);
      expect(_key('calendar-new-tradition'), findsNothing);
      expect(
        find.widgetWithText(FloatingActionButton, _de.calendarNewEvent),
        findsOneWidget,
      );
    });

    _test('Settings: no module group, the functions and the Ferien row', (
      t,
    ) async {
      final c = await _app(t, switches: _allOff);
      await _go(t, c, Routes.settings);
      for (final group in ['tasks', 'meals', 'shopping', 'rituals']) {
        expect(_key('settings-group-$group'), findsNothing, reason: group);
      }
      expect(_key('settings-group-family'), findsOneWidget);
      expect(_key('settings-group-calendar'), findsOneWidget);

      await _go(t, c, Routes.settingsFamily);
      expect(
        find.text(_de.settingsSectionFunctions, skipOffstage: false),
        findsOneWidget,
      );

      await _go(t, c, Routes.settingsCalendar);
      final ferien = _key('settings-school-holidays');
      expect(ferien, findsOneWidget);
      expect(_key('settings-services'), findsNothing);
      await t.ensureVisible(ferien);
      await t.tap(ferien);
      await t.pumpAndSettle();
      expect(find.text('Herbstferien'), findsOneWidget);
    });

    _test('the search finds the appointments and the settings only', (t) async {
      await _app(t, switches: _allOff);
      await _search(t, 'wusel');
      expect(find.byType(SearchPage), findsOneWidget);
      expect(_section('events'), findsOneWidget);
      expect(_section('settings'), findsOneWidget);
      for (final section in ['tasks', 'recipes', 'shopping']) {
        expect(_section(section), findsNothing, reason: section);
      }
    });

    _test('the kid home: Mein Tag and the family, nothing of a module', (
      t,
    ) async {
      await _app(t, switches: _allOff, current: _kidTablet());
      expect(find.byType(KidHome), findsOneWidget);
      await _choose(t, kidId);
      expect(
        [
          for (final d in t.widgetList<NavigationDestination>(
            find.byType(NavigationDestination),
          ))
            d.tooltip ?? '',
        ],
        [_de.kidTabToday, _de.kidTabFamily],
      );
      expect(find.byKey(const ValueKey('kid-greeting')), findsOneWidget);
      expect(find.text('Zahnarzt'), findsOneWidget);
      expect(find.byType(KidTasksSection), findsNothing);
      expect(find.byType(KidSchoolSection), findsNothing);
      expect(find.byType(KidCountdowns), findsNothing);
    });

    _test('the simple view: the days and the appointments', (t) async {
      await _app(t, switches: _allOff, current: _kidTablet());
      await _choose(t, _lena);
      expect(find.byType(KidSimpleHome), findsOneWidget);
      expect(find.text('Zahnarzt'), findsOneWidget);
      expect(find.byKey(const ValueKey('kid-simple-shopping')), findsNothing);
      expect(find.byKey(const ValueKey('kid-simple-points')), findsNothing);
      expect(find.byType(KidSimpleSchool), findsNothing);
    });

    _test('the wall: its own parts and no footer', (t) async {
      await _app(
        t,
        switches: _allOff,
        current: _wall(),
        size: const Size(1280, 800),
        board: _board(),
        // Not on a birthday: Wusel's line in the header is a known layout assertion
        // there, apart from the modules (see the pull request).
        birthday: false,
      );
      expect(find.byType(BoardHeader), findsOneWidget);
      expect(find.byType(PresenceRows), findsOneWidget);
      expect(find.text('Zahnarzt'), findsWidgets);
      // Nothing for the footer to show, and not night: no bar (specs/09).
      expect(find.byType(BoardFooter), findsOneWidget);
      expect(t.getSize(find.byType(BoardFooter)).height, 0);
      for (final MapEntry(key: id, value: part) in _wallParts.entries) {
        expect(part(), findsNothing, reason: id);
      }
    });
  });

  group('with every module on', () {
    _test('the adult home: every tab, and each module\'s part of Today', (
      t,
    ) async {
      await _app(t, switches: _allOn);
      expect(_destinations(t), hasLength(HomeTab.values.length));
      _expectTodayCore();
      expect(_onToday(find.text(_de.todayStartSchool)), findsOneWidget);
      for (final MapEntry(key: id, value: part) in _todayParts.entries) {
        expect(part(), findsOneWidget, reason: id);
      }
    });

    _test('the calendar: the trips\' and the tradition\'s buttons', (t) async {
      await _app(t, switches: _allOn, size: const Size(1000, 1600));
      await openTab(t, _de.calendarTitle);
      expect(_key('calendar-trips'), findsOneWidget);
      expect(_key('calendar-new-tradition'), findsOneWidget);
    });

    _test('Settings: each module\'s group and rows', (t) async {
      final c = await _app(t, switches: _allOn);
      await _go(t, c, Routes.settings);
      for (final group in ['tasks', 'meals', 'shopping', 'rituals']) {
        expect(_key('settings-group-$group'), findsOneWidget, reason: group);
      }
      await _go(t, c, Routes.settingsCalendar);
      expect(_key('settings-school-holidays'), findsOneWidget);
      expect(_key('settings-services'), findsOneWidget);
    });

    _test('the search: a section of each module beside its own', (t) async {
      await _app(t, switches: _allOn);
      await _search(t, 'wusel');
      for (final section in [
        'events',
        'tasks',
        'recipes',
        'shopping',
        'settings',
      ]) {
        expect(_section(section), findsOneWidget, reason: section);
      }
    });

    _test('the kid home: a tab of each module', (t) async {
      await _app(t, switches: _allOn, current: _kidTablet());
      await _choose(t, kidId);
      expect(
        [
          for (final d in t.widgetList<NavigationDestination>(
            find.byType(NavigationDestination),
          ))
            d.tooltip ?? '',
        ],
        [
          _de.kidTabToday,
          _de.kidTabSchool,
          _de.kidTabPoints,
          _de.kidTabShopping,
          _de.kidTabFamily,
        ],
      );
    });

    _test('the wall: the chores, the list and the meals', (t) async {
      await _app(
        t,
        switches: _allOn,
        current: _wall(),
        size: const Size(1280, 800),
        board: _board(),
        // Not on a birthday: Wusel's line in the header is a known layout assertion
        // there, apart from the modules (see the pull request).
        birthday: false,
      );
      for (final id in ['tasks', 'shopping', 'meals']) {
        expect(_wallParts[id]!(), findsWidgets, reason: id);
      }
    });
  });
}
