import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/birthdays/ui/birthday_today_card.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/meals/application/meals_providers.dart';
import 'package:wuselwall/features/meals/domain/meal_models.dart';
import 'package:wuselwall/features/rituals/ui/ritual_cards.dart';
import 'package:wuselwall/features/shopping/ui/shopping_today.dart';
import 'package:wuselwall/features/tasks/ui/approvals_card.dart';
import 'package:wuselwall/features/today/application/today_providers.dart';
import 'package:wuselwall/features/today/application/today_slots.dart';
import 'package:wuselwall/features/today/domain/getting_started.dart';
import 'package:wuselwall/features/today/domain/notice.dart';
import 'package:wuselwall/features/today/ui/getting_started_card.dart';
import 'package:wuselwall/features/today/ui/today_page.dart';
import 'package:wuselwall/features/trips/ui/trip_today_card.dart';
import 'package:wuselwall/l10n/generated/app_localizations_de.dart';

import '../support/fake_getting_started.dart';
import '../support/fake_meals.dart';
import '../support/fake_notices.dart';
import '../support/fake_tasks.dart';
import '../support/fakes.dart';

final _de = AppLocalizationsDe();
final _today = DateTime(2026, 10, 20);
const _tall = Size(390, 2400);

String _ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

final _joined = AppNotice(
  key: 'join:7',
  kind: NoticeKind.join,
  name: 'Julia',
  at: DateTime(2026, 10, 20, 8),
);

final _shoppingTrip = AppNotice(
  key: 'shopping:run-1',
  kind: NoticeKind.shopping,
  name: 'Mama',
  listId: 'l1',
  listName: 'Baumarkt',
  at: DateTime(2026, 10, 20, 8, 30),
);

Occurrence _dentist() => Occurrence(
  id: 'today-event',
  eventId: 'event',
  calendarId: 'calendar',
  title: 'Dentist appointment',
  kind: EventKind.appointment,
  status: EventStatus.confirmed,
  importance: Importance.normal,
  allDay: false,
  start: DateTime(2026, 10, 20, 16),
  end: DateTime(2026, 10, 20, 17),
  localStartDate: _today,
  localEndDate: _today,
  localStarts: const TimeOfDay(hour: 16, minute: 0),
  localEnds: const TimeOfDay(hour: 17, minute: 0),
);

/// One chore of the acting guardian today, and one ticked chore of a child that waits
/// for the guardian's check.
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
  },
);

/// The modules of the app without [without], then [extra].
List<FamilyModule> _modules({
  Set<String> without = const {},
  List<FamilyModule> extra = const [],
}) => [
  for (final m in familyModules)
    if (!without.contains(m.id)) m,
  ...extra,
];

/// The adult Today tab of the reference household with something from every module:
/// a notice of each kind, a chore and a check, a warm meal, open items, an appointment.
Future<ProviderContainer> _pump(
  WidgetTester t, {
  List<FamilyModule>? modules,
  Map<String, bool>? switches,
  bool withEvent = true,
  bool withData = true,
  List<GettingStartedItem> start = const [
    GettingStartedItem(item: StartItem.setPin, done: true),
    GettingStartedItem(item: StartItem.wallDisplay, done: false),
  ],
  Size size = _tall,
}) async {
  final container = await pumpApp(
    t,
    size: size,
    overrides: [
      ...baseOverrides(
        identity: FakeIdentityRepository(current: device()),
        now: _today.add(const Duration(hours: 9)),
      ),
      familyModulesProvider.overrideWithValue(modules ?? familyModules),
      if (switches != null) moduleSwitchesProvider.overrideWithValue(switches),
      if (withData) defaultShoppingOpenProvider.overrideWithValue(3),
    ],
    calendar: FakeCalendarRepository([if (withEvent) _dentist()]),
    tasks: withData ? _tasks() : null,
    meals: FakeMealsRepository(
      entries: [
        if (withData)
          MealEntry(
            id: 'm-warm',
            onDate: _today,
            slot: warmSlotOf(_today, const []),
            title: 'Kartoffelsuppe',
          ),
      ],
    ),
    notices: FakeNoticesRepository([_joined, if (withData) _shoppingTrip]),
    gettingStarted: FakeGettingStartedRepository(start),
  );
  // Make sure the Today tab is the one on screen.
  await t.tap(find.text(_de.todayTitle).last);
  await t.pumpAndSettle();
  return container;
}

String _mealLine() {
  final slot = warmSlotOf(_today, const []);
  return _de.todayMealLine(
    slot == PlanSlot.dinner ? _de.mealsSlotDinner : _de.mealsSlotLunch,
    'Kartoffelsuppe',
  );
}

final _page = find.byType(TodayPage);
Finder _onToday(Finder f) => find.descendant(of: _page, matching: f);

/// What each module shows on Today, as a finder that finds it once.
final _parts = <String, List<Finder Function()>>{
  'tasks': [
    () => _onToday(find.text(_de.todayApprovalsTitle)),
    () => _onToday(find.text(_de.todayTasksTitle)),
    () => _onToday(find.text('Müll rausbringen')),
  ],
  'meals': [
    () => _onToday(find.text(_de.todayMealTitle)),
    () => _onToday(find.text(_mealLine())),
  ],
  'shopping': [
    () => _onToday(find.text(_de.todayNoticeShopping('Mama', 'Baumarkt'))),
    () => _onToday(find.text(_de.todayShoppingTitle)),
    () => _onToday(find.text(_de.todayShoppingOpen(3))),
  ],
  'trips': [() => _onToday(find.byType(TripTodayCard))],
  'rituals': [() => _onToday(find.byType(RitualCards))],
};

/// What Today shows of its own, whatever the modules.
void _expectCore() {
  expect(_onToday(find.text(_de.todayNoticeJoined('Julia'))), findsOneWidget);
  expect(_onToday(find.byType(GettingStartedCard)), findsOneWidget);
  expect(_onToday(find.text(_de.todayAgendaTitle)), findsOneWidget);
  expect(_onToday(find.text('Dentist appointment')), findsOneWidget);
}

double _top(Finder f) => f.evaluate().isEmpty
    ? throw TestFailure('not on screen: $f')
    : (f.evaluate().first.renderObject! as RenderBox)
          .localToGlobal(Offset.zero)
          .dy;

/// A module of this test only: one marker in each of Today's slots, placed between the
/// real modules' parts by its orders.
FamilyModule _markers({required void Function() onRefresh}) => FamilyModule(
  id: 'markers',
  name: (_) => 'markers',
  description: (_) => 'markers',
  icon: Icons.flag,
  contributions: [
    todayAlertSlot.add(const Text('marker-alert'), order: 10),
    todayCardSlot.add(const Text('marker-card'), order: 15),
    todayMomentSlot.add(const Text('marker-moment'), order: 15),
    todayAgendaSlot.add(
      (ref, today, actor) async => TodayBlock(
        title: (_) => 'marker-agenda',
        rows: [Text('marker-agenda-row ${_ymd(today)} $actor')],
      ),
      order: 15,
    ),
    todaySummarySlot.add(
      (ref) =>
          TodayBlock(title: (_) => 'marker-summary', rows: const [Text('x')]),
      order: 20,
    ),
    todayNoticeSlot.add((
      kind: NoticeKind.shopping,
      look: (context, ref, notice) => (
        icon: Icons.flag,
        text: 'marker-notice ${notice.name}',
        linkLabel: 'marker-link',
        onLink: () {},
      ),
    )),
    todayRefreshSlot.add((container) async => onRefresh()),
  ],
);

void main() {
  testWidgets('with every module on, each module\'s part is on Today', (
    t,
  ) async {
    await _pump(t);
    _expectCore();
    for (final MapEntry(key: id, value: finders) in _parts.entries) {
      for (final f in finders) {
        expect(f(), findsOneWidget, reason: id);
      }
    }
  });

  for (final id in _parts.keys) {
    testWidgets('with $id left out, its part is absent and the rest stays', (
      t,
    ) async {
      await _pump(t, modules: _modules(without: {id}));
      _expectCore();
      for (final MapEntry(key: other, value: finders) in _parts.entries) {
        for (final f in finders) {
          expect(
            f(),
            other == id ? findsNothing : findsOneWidget,
            reason: '$other with $id out',
          );
        }
      }
    });
  }

  testWidgets('a module switched off by the family adds nothing either', (
    t,
  ) async {
    await _pump(t, switches: const {'tasks': false, 'shopping': false});
    _expectCore();
    for (final id in ['tasks', 'shopping']) {
      for (final f in _parts[id]!) {
        expect(f(), findsNothing, reason: id);
      }
    }
    for (final id in ['meals', 'trips', 'rituals']) {
      for (final f in _parts[id]!) {
        expect(f(), findsOneWidget, reason: id);
      }
    }
  });

  group('with every module off', () {
    for (final (name, size) in [
      ('a phone', const Size(390, 844)),
      ('a wide screen with the rail', const Size(1000, 1600)),
    ]) {
      testWidgets('Today still shows its own parts on $name', (t) async {
        await _pump(t, modules: const [], size: size);
        _expectCore();
        for (final finders in _parts.values) {
          for (final f in finders) {
            expect(f(), findsNothing);
          }
        }
        expect(t.takeException(), isNull);
      });

      testWidgets('an empty day still says so on $name', (t) async {
        await _pump(
          t,
          modules: const [],
          size: size,
          withEvent: false,
          withData: false,
        );
        expect(_onToday(find.text(_de.todayEmpty)), findsOneWidget);
        expect(_onToday(find.text(_de.calendarNewEvent)), findsOneWidget);
      });
    }
  });

  testWidgets('the Stundenplan\'s step of getting started needs the module', (
    t,
  ) async {
    const start = [
      GettingStartedItem(item: StartItem.wallDisplay, done: false),
      GettingStartedItem(item: StartItem.school, done: false),
    ];
    await _pump(t, start: start);
    expect(_onToday(find.text(_de.todayStartSchool)), findsOneWidget);
    await t.pumpWidget(const SizedBox());

    // A server that still lists it: the app leads nowhere, so it does not show it.
    await _pump(t, start: start, switches: const {'school': false});
    expect(_onToday(find.text(_de.todayStartSchool)), findsNothing);
    expect(_onToday(find.text(_de.todayStartWallDisplay)), findsOneWidget);
  });

  testWidgets('an empty day with every module on still says so', (t) async {
    await _pump(t, withEvent: false, withData: false);
    expect(_onToday(find.text(_de.todayEmpty)), findsOneWidget);
  });

  testWidgets('a module\'s marker in each slot appears at its place', (
    t,
  ) async {
    var refreshed = 0;
    final container = await _pump(
      t,
      modules: _modules(
        // The marker module tells the shopping trip in its place.
        without: {'shopping'},
        extra: [_markers(onRefresh: () => refreshed++)],
      ),
    );
    final notice = _onToday(find.text(_de.todayNoticeJoined('Julia')));
    final trip = _onToday(find.text('marker-notice Mama'));
    final approvals = _onToday(find.byType(ApprovalsCard));
    final alert = _onToday(find.text('marker-alert'));
    final setup = _onToday(find.byType(GettingStartedCard));
    final trips = _onToday(find.byType(TripTodayCard));
    final card = _onToday(find.text('marker-card'));
    final birthday = _onToday(find.byType(BirthdayTodayCard));
    final moment = _onToday(find.text('marker-moment'));
    final rituals = _onToday(find.byType(RitualCards));
    final events = _onToday(find.text(_de.todayAgendaTitle));
    final tasks = _onToday(find.text(_de.todayTasksTitle));
    final agenda = _onToday(find.text('marker-agenda'));
    final meals = _onToday(find.text(_de.todayMealTitle));
    final summary = _onToday(find.text('marker-summary'));

    expect(_onToday(find.text('marker-link')), findsOneWidget);
    expect(
      _onToday(find.text('marker-agenda-row ${_ymd(_today)} $guardianId')),
      findsOneWidget,
    );
    final order = [
      notice,
      trip,
      approvals,
      alert,
      setup,
      trips,
      card,
      birthday,
      moment,
      rituals,
      events,
      tasks,
      agenda,
      meals,
      summary,
    ];
    for (var i = 1; i < order.length; i++) {
      expect(
        _top(order[i]),
        greaterThanOrEqualTo(_top(order[i - 1])),
        reason: '${order[i]} after ${order[i - 1]}',
      );
    }

    await refreshToday(container);
    expect(refreshed, 1);
  });
}
