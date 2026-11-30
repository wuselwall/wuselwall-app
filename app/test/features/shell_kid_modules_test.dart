import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/theme/ui_register.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/demo/demo_repositories.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/board/ui/board_presence.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/kid/application/child_view.dart';
import 'package:wuselwall/features/kid/application/kid_providers.dart';
import 'package:wuselwall/features/kid/application/kid_slots.dart';
import 'package:wuselwall/features/kid/ui/kid_home.dart';
import 'package:wuselwall/features/kid/ui/kid_simple_home.dart';
import 'package:wuselwall/features/kid/ui/kid_today_page.dart';
import 'package:wuselwall/features/rituals/ui/countdown_widgets.dart';
import 'package:wuselwall/features/rituals/ui/meal_wish_widgets.dart';
import 'package:wuselwall/features/rituals/ui/table_question_widgets.dart';
import 'package:wuselwall/features/rituals/ui/week_review_widgets.dart';
import 'package:wuselwall/features/school/ui/kid_school.dart';
import 'package:wuselwall/features/settings/data/household_settings_repository.dart';
import 'package:wuselwall/features/settings/domain/household_setting.dart';
import 'package:wuselwall/features/tasks/ui/kid_chores.dart';
import 'package:wuselwall/l10n/generated/app_localizations.dart';

import '../support/fakes.dart';

/// The kid register as a shell (ADR-024): the kid home's tabs, "Mein Tag" and the simple
/// view read their slots, the modules fill them, and a module that is off leaves no
/// trace. The behaviour with every module on is in kid_simple_view_test.dart,
/// kid_moments_test.dart and the other kid tests, unchanged.
const _anna = 'p-anna'; // eight: the simple view
const _ben = 'p-ben'; // thirteen: the kid home's tabs

final _en = lookupAppLocalizations(const Locale('en'));

final _members = [
  const Member(
    id: guardianId,
    displayName: 'Papa',
    color: Color(0xFF2E7D6B),
    role: Role.guardian,
    active: true,
  ),
  Member(
    id: _anna,
    displayName: 'Anna',
    color: const Color(0xFFFF8800),
    role: Role.member,
    active: true,
    isChild: true,
    hasAccount: false,
    birthday: youngChildBirthday(),
  ),
  Member(
    id: _ben,
    displayName: 'Ben',
    color: const Color(0xFF1D4E89),
    role: Role.member,
    active: true,
    isChild: true,
    hasAccount: false,
    birthday: olderChildBirthday(),
  ),
];

class _Settings implements HouseholdSettingsRepository {
  _Settings(this.rows);

  final List<SettingEntry> rows;

  @override
  Future<Result<List<SettingEntry>>> all() async => Ok(List.of(rows));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The demo catalogue with both switches for children on and the modules [off]
/// switched off by the family.
List<SettingEntry> _catalogue(Set<String> off) => [
  for (final e in demoSettingCatalogue())
    if (off.contains(moduleOfSwitch(e.key)) ||
        e.key == kidShoppingKey ||
        e.key == kidCalendarKey)
      SettingEntry(
        key: e.key,
        scope: e.scope,
        type: e.type,
        constraints: e.constraints,
        selfService: e.selfService,
        defaultValue: e.defaultValue,
        value: !off.contains(moduleOfSwitch(e.key)),
        isDefault: false,
      )
    else
      e,
];

DateTime _today() => DateTime(testNow().year, testNow().month, testNow().day);

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// An appointment today at 23:00 for [who], so it is still to come whatever the time.
Occurrence _lateToday(String id, String title, String who) {
  final day = _today();
  return Occurrence(
    id: id,
    eventId: 'e-$id',
    calendarId: 'c',
    title: title,
    kind: EventKind.appointment,
    status: EventStatus.confirmed,
    importance: Importance.normal,
    allDay: false,
    start: DateTime(day.year, day.month, day.day, 23),
    end: DateTime(day.year, day.month, day.day, 23, 30),
    localStartDate: day,
    localEndDate: day,
    localStarts: const TimeOfDay(hour: 23, minute: 0),
    localEnds: const TimeOfDay(hour: 23, minute: 30),
    attendeeIds: [who],
  );
}

/// The wall's week board with the family, for the simple view on the wall.
WeekBoard _wallBoard() {
  final today = testNow();
  final monday = _today().subtract(Duration(days: today.weekday - 1));
  return WeekBoard.fromJson({
    'week_start': _iso(monday),
    'today': _iso(today),
    'generated_at': today.toUtc().toIso8601String(),
    'members': [
      {
        'id': guardianId,
        'display_name': 'Papa',
        'color': '#2E7D6B',
        'kind': 'adult',
      },
      {
        'id': _anna,
        'display_name': 'Anna',
        'color': '#FF8800',
        'kind': 'child',
      },
      {'id': _ben, 'display_name': 'Ben', 'color': '#1D4E89', 'kind': 'child'},
    ],
    'presence': <Map<String, dynamic>>[],
    'timetables': <Map<String, dynamic>>[],
    'days': [
      for (var i = 0; i < 7; i++)
        {
          'date': _iso(monday.add(Duration(days: i))),
          'events': <Map<String, dynamic>>[],
          'busy_until': <Map<String, dynamic>>[],
          'school': <Map<String, dynamic>>[],
        },
    ],
    'open_tasks': <Map<String, dynamic>>[],
    'shopping_count': 0,
  });
}

ProviderContainer? _running;

void _test(String name, Future<void> Function(WidgetTester t) body) {
  testWidgets(name, (t) async {
    await body(t);
    final container = _running;
    if (container != null) await unmountApp(t, container);
    _running = null;
  });
}

/// The kids' tablet (or the wall with [wall]) with the modules [off] switched off by
/// the family, or only [modules] in the app.
Future<ProviderContainer> _pump(
  WidgetTester t, {
  Set<String> off = const {},
  List<FamilyModule>? modules,
  bool wall = false,
}) async {
  final container = await pumpApp(
    t,
    locale: const Locale('en'),
    overrides: [
      ...baseOverrides(
        identity: FakeIdentityRepository(
          current: device(
            deviceClass: wall ? DeviceClass.kiosk : DeviceClass.shared,
            register: wall ? UiRegister.kiosk : UiRegister.kid,
          ),
          members: _members,
        ),
        shopping: FakeShoppingRepository([item('i1', 'Milk')]),
      ),
      householdSettingsRepositoryProvider.overrideWithValue(
        _Settings(_catalogue(off)),
      ),
      if (modules != null) familyModulesProvider.overrideWithValue(modules),
    ],
    calendar: FakeCalendarRepository([
      _lateToday('a', 'Dentist Anna', _anna),
      _lateToday('b', 'Football Ben', _ben),
    ]),
    board: wall ? FakeBoardRepository(_wallBoard()) : null,
  );
  _running = container;
  return container;
}

Future<void> _choose(WidgetTester t, String who) async {
  final exit = find.byKey(const ValueKey('acting-exit'));
  if (exit.evaluate().isNotEmpty) {
    await t.ensureVisible(exit);
    await t.tap(exit);
    await t.pumpAndSettle();
  }
  final picker = find.byKey(ValueKey('kid-pick-$who'));
  await t.ensureVisible(picker);
  await t.tap(picker);
  await t.pumpAndSettle();
}

/// The kid home's destinations, by their full labels.
List<String> _tabs(WidgetTester t) => [
  for (final d in t.widgetList<NavigationDestination>(
    find.byType(NavigationDestination),
  ))
    d.tooltip ?? '',
];

final _allTabs = [
  _en.kidTabToday,
  _en.kidTabSchool,
  _en.kidTabPoints,
  _en.kidTabShopping,
  _en.kidTabFamily,
];

/// What each module puts on "Mein Tag" and in the simple view, and its tab.
final _parts =
    <String, ({String? tab, List<Finder> today, List<Finder> simple})>{
      'tasks': (
        tab: _en.kidTabPoints,
        today: [find.byType(KidTasksSection), find.byType(KidPointsBalance)],
        simple: [
          find.byType(KidTasksSection),
          find.byKey(const ValueKey('kid-simple-points')),
        ],
      ),
      'school': (
        tab: _en.kidTabSchool,
        today: [find.byType(KidSchoolSection)],
        simple: [find.byType(KidSimpleSchool)],
      ),
      'rituals': (
        tab: null,
        today: [
          find.byType(WeekReviewCard),
          find.byType(TableQuestionCard),
          find.byType(KidCountdowns),
          find.byType(KidWishCard),
        ],
        simple: [
          find.byType(WeekReviewCard),
          find.byType(TableQuestionCard),
          find.byType(KidWishCard),
        ],
      ),
      'shopping': (
        tab: _en.kidTabShopping,
        today: const [],
        simple: [find.byKey(const ValueKey('kid-simple-shopping'))],
      ),
    };

/// The parts of the kid register that are core, on "Mein Tag" and in the simple view.
void _expectCore(WidgetTester t) {
  expect(find.byKey(const ValueKey('kid-greeting')), findsOneWidget);
  expect(find.byType(KidMealCard), findsOneWidget);
  expect(find.byType(KidEventsSection), findsOneWidget);
}

double _top(WidgetTester t, Finder f) => t.getTopLeft(f.first).dy;

/// A module of the test only: a marker in each of the kid register's slots.
FamilyModule _markers({required void Function() listened}) {
  List<Widget> marker(String name) => [Text(name, key: ValueKey(name))];
  return FamilyModule(
    id: 'marker',
    name: (_) => 'marker',
    description: (_) => 'marker',
    icon: Icons.flag,
    contributions: [
      kidBalanceSlot.add((day) => const Text('m-balance')),
      kidGreetingNewsSlot.add(
        (context, ref, actor) => KidGreetingNews(tradition: () => 'Marker Day'),
      ),
      kidListenSlot.add((ref, actor) => listened()),
      kidUnderGreetingSlot.add(
        (context, ref, day) => [
          TextButton(
            key: const ValueKey('m-under-greeting'),
            onPressed: () => day.open(KidTab.points),
            child: const Text('m-under-greeting'),
          ),
        ],
      ),
      kidTodaySectionsSlot.add(
        (context, ref, day) => marker('m-today-sections'),
      ),
      kidSimpleLeadSlot.add((context, ref, day) => marker('m-simple-lead')),
      kidSimpleBeforeEventsSlot.add(
        (context, ref, day) => marker('m-simple-before-events'),
      ),
      kidAfterMealSlot.add((context, ref, day) => marker('m-after-meal')),
      kidSimpleEndSlot.add((context, ref, day) => marker('m-simple-end')),
      // A day ahead with nothing but the marker's is not empty.
      kidDayBusySlot.add((ref, day) => true),
      kidTabSlot.add((
        tab: KidTab.points,
        offered: null,
        build: (actor) => Text('m-tab-$actor'),
      )),
      kidSimplePageSlot.add((
        tab: KidTab.points,
        offered: null,
        build: (open) => Text('m-page-${open.member.id}'),
      )),
      shoppingOfferSlot.add((ref) => true),
    ],
  );
}

void main() {
  group('with every module on', () {
    _test('Mein Tag and the tabs carry each module\'s part', (t) async {
      await _pump(t);
      await _choose(t, _ben);

      expect(_tabs(t), _allTabs);
      _expectCore(t);
      for (final MapEntry(key: id, value: parts) in _parts.entries) {
        for (final part in parts.today) {
          expect(part, findsOneWidget, reason: '$id: $part');
        }
      }
    });

    _test('the simple view carries each module\'s part', (t) async {
      await _pump(t);
      await _choose(t, _anna);

      expect(find.byType(KidSimpleHome), findsOneWidget);
      _expectCore(t);
      for (final MapEntry(key: id, value: parts) in _parts.entries) {
        for (final part in parts.simple) {
          expect(part, findsOneWidget, reason: '$id: $part');
        }
      }
    });
  });

  group('a module switched off by the family leaves no trace', () {
    for (final id in _parts.keys) {
      _test('$id: its tab and its parts go, the rest stays', (t) async {
        final c = await _pump(t, off: {id});
        await _choose(t, _ben);

        expect(_tabs(t), [
          for (final tab in _allTabs)
            if (tab != _parts[id]!.tab) tab,
        ]);
        _expectCore(t);
        for (final MapEntry(key: other, value: parts) in _parts.entries) {
          for (final part in parts.today) {
            expect(
              part,
              other == id ? findsNothing : findsOneWidget,
              reason: 'Mein Tag, $other: $part',
            );
          }
        }

        await _choose(t, _anna);
        expect(find.byType(KidSimpleHome), findsOneWidget);
        _expectCore(t);
        for (final MapEntry(key: other, value: parts) in _parts.entries) {
          for (final part in parts.simple) {
            expect(
              part,
              other == id ? findsNothing : findsOneWidget,
              reason: 'simple view, $other: $part',
            );
          }
        }
        // The family's switch for children no longer offers a list that is not there.
        expect(c.read(shoppingOfferedProvider), id != 'shopping');
      });
    }
  });

  group('with every module off', () {
    final all = {for (final m in familyModules) m.id};

    _test('the kid home keeps Mein Tag and the family', (t) async {
      final c = await _pump(t, off: all);
      // Nobody chosen yet: the picker still builds.
      expect(find.byType(KidHome), findsOneWidget);
      expect(find.byKey(ValueKey('kid-pick-$_ben')), findsOneWidget);

      await _choose(t, _ben);
      expect(_tabs(t), [_en.kidTabToday, _en.kidTabFamily]);
      _expectCore(t);
      expect(find.text('Football Ben'), findsOneWidget);
      for (final parts in _parts.values) {
        for (final part in parts.today) {
          expect(part, findsNothing);
        }
      }
      // The greeting has no points beside it.
      expect(find.byType(KidPointsBalance), findsNothing);

      await t.tap(find.text(_en.kidTabFamily));
      await t.pumpAndSettle();
      expect(find.byType(KidTodayPage), findsNothing);
      expect(c.read(shoppingOfferedProvider), isFalse);
    });

    _test('the simple view keeps the days, the appointments and the meal', (
      t,
    ) async {
      await _pump(t, off: all);
      await _choose(t, _anna);

      expect(find.byType(KidSimpleHome), findsOneWidget);
      _expectCore(t);
      expect(find.text('Dentist Anna'), findsOneWidget);
      for (final parts in _parts.values) {
        for (final part in parts.simple) {
          expect(part, findsNothing);
        }
      }
      // A day ahead with nothing on it says so.
      await t.tap(find.byKey(const ValueKey('kid-simple-day-1')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('kid-simple-nothing')), findsOneWidget);
    });

    _test('the simple view on the wall builds', (t) async {
      await _pump(t, off: all, wall: true);
      await t.tap(
        find.descendant(
          of: find.byType(PresenceRows),
          matching: find.text('Anna'),
        ),
      );
      await t.pumpAndSettle();

      expect(find.byType(KidSimpleHome), findsOneWidget);
      expect(find.byKey(const ValueKey('kid-simple-week')), findsOneWidget);
      _expectCore(t);
      for (final parts in _parts.values) {
        for (final part in parts.simple) {
          expect(part, findsNothing);
        }
      }
    });
  });

  group('the kid register reads its slots', () {
    _test('Mein Tag places each marker where its slot is', (t) async {
      var listened = 0;
      await _pump(t, modules: [_markers(listened: () => listened++)]);
      await _choose(t, _ben);

      expect(_tabs(t), [_en.kidTabToday, _en.kidTabPoints, _en.kidTabFamily]);
      expect(listened, greaterThan(0));
      // The balance beside the greeting, and the greeting's news.
      expect(
        find.descendant(
          of: find.byType(KidGreeting),
          matching: find.text('m-balance'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('kid-greeting')),
          matching: find.textContaining(_en.wuselFactTradition('Marker Day')),
        ),
        findsOneWidget,
      );
      // Greeting, under it, the sections, the meal, after it, the appointments.
      final order = [
        find.byKey(const ValueKey('kid-greeting')),
        find.byKey(const ValueKey('m-under-greeting')),
        find.byKey(const ValueKey('m-today-sections')),
        find.byKey(const ValueKey('m-after-meal')),
        find.text('Football Ben'),
      ];
      for (var i = 1; i < order.length; i++) {
        expect(
          _top(t, order[i]),
          greaterThan(_top(t, order[i - 1])),
          reason: '${order[i]} after ${order[i - 1]}',
        );
      }
      expect(find.byKey(const ValueKey('m-simple-lead')), findsNothing);
      expect(find.byKey(const ValueKey('m-simple-end')), findsNothing);

      // The module's tab.
      await t.tap(find.text(_en.kidTabPoints));
      await t.pumpAndSettle();
      expect(find.text('m-tab-$_ben'), findsOneWidget);
    });

    _test('the simple view places each marker where its slot is', (t) async {
      final c = await _pump(t, modules: [_markers(listened: () {})]);
      await _choose(t, _anna);

      expect(c.read(shoppingOfferedProvider), isTrue);
      final order = [
        find.byKey(const ValueKey('kid-greeting')),
        find.byKey(const ValueKey('m-under-greeting')),
        find.byKey(const ValueKey('kid-simple-day-0')),
        find.byKey(const ValueKey('m-simple-lead')),
        find.byKey(const ValueKey('m-simple-before-events')),
        find.text('Dentist Anna'),
        find.byKey(const ValueKey('m-after-meal')),
        find.byKey(const ValueKey('m-simple-end')),
      ];
      for (var i = 1; i < order.length; i++) {
        expect(
          _top(t, order[i]),
          greaterThan(_top(t, order[i - 1])),
          reason: '${order[i]} after ${order[i - 1]}',
        );
      }
      expect(find.byKey(const ValueKey('m-today-sections')), findsNothing);

      // A day ahead the marker says it is busy: no "nothing planned".
      await t.tap(find.byKey(const ValueKey('kid-simple-day-1')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('kid-simple-nothing')), findsNothing);

      // A part opens the module's page inside the home, and back.
      await t.tap(find.byKey(const ValueKey('m-under-greeting')));
      await t.pumpAndSettle();
      expect(find.text('m-page-$_anna'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('kid-simple-back')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('kid-simple-days')), findsOneWidget);
    });
  });
}
