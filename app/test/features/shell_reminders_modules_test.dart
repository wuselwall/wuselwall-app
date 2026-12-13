import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/core/notifications/notification_scheduler.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/reminders/application/reminder_slots.dart';
import 'package:wuselwall/features/reminders/domain/reminder_plan.dart';
import 'package:wuselwall/features/settings/application/settings_groups.dart';
import 'package:wuselwall/features/settings/ui/settings_group_page.dart';
import 'package:wuselwall/l10n/generated/app_localizations_de.dart';

import '../support/fake_notifications.dart';
import '../support/fake_school.dart';
import '../support/fake_tasks.dart';
import '../support/fakes.dart';

// The phone's reminders as a shell (ADR-024): the appointments are the plan's own; the
// chores in the morning summary come from the tasks module and the evening packing
// reminder from the school module, through the reminders' slots.

final _de = AppLocalizationsDe();

DateTime _day(int offset) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day + offset);
}

String _iso(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// The guardian's member settings: the morning summary at 07:00, the packing reminder at
/// 19:00, no event reminder of their own.
List<Map<String, dynamic>> _settingRows() {
  Map<String, dynamic> row(String key, String type, Object? value) => {
    'key': key,
    'scope': 'member',
    'type': type,
    'constraints': {'nullable': true},
    'self_service': true,
    'default_value': value,
    'value': value,
    'is_default': true,
    'profile_id': null,
    'device_id': null,
  };
  return [
    row('notify.morning_summary', 'time', '07:00'),
    row('notify.event_reminder', 'integer', null),
    row('notify.packing_reminder', 'time', '19:00'),
    row('notify.shopping_start', 'boolean', true),
  ];
}

/// One open chore of the guardian's, the day after tomorrow.
FakeTasksApi _tasks() => FakeTasksApi(
  tables: {
    'settings': _settingRows(),
    'task_instances': [
      instanceRow(
        id: 'i-1',
        title: 'Müll',
        assignee: guardianId,
        dueOn: _iso(_day(2)),
      ),
    ],
  },
);

/// The child's gym bag for the day after tomorrow: the evening before it is tomorrow.
FakeSchoolRepository _school() => FakeSchoolRepository()
  ..packItems.add({
    'id': 'pk-1',
    'member_id': kidId,
    'date': _iso(_day(2)),
    'title': 'Turnsack',
  });

/// The family's switches, changed while the app runs.
final _switches = NotifierProvider<_Switches, Map<String, bool>>(_Switches.new);

class _Switches extends Notifier<Map<String, bool>> {
  @override
  Map<String, bool> build() => const {};

  void set(Map<String, bool> value) => state = value;
}

FamilyModule _marker() => FamilyModule(
  id: 'marker',
  name: (_) => 'Marker',
  description: (_) => 'Marker',
  icon: Icons.extension,
  contributions: [
    reminderMorningSlot.add(
      (ref, request) async => MorningAddition(
        choresByDay: {
          for (var i = 0; i < planDays; i++) _day(i): i == 2 ? 2 : 0,
        },
      ),
    ),
    reminderPlannerSlot.add(
      (ref, request) async => [
        Reminder(
          when: DateTime(_day(3).year, _day(3).month, _day(3).day, 12),
          title: 'Marker',
          body: request.actor,
          channel: const NotificationChannel(id: 'marker', name: 'Marker'),
        ),
      ],
    ),
  ],
);

Future<(ProviderContainer, FakeNotificationScheduler)> _pump(
  WidgetTester t, {
  List<FamilyModule>? modules,
  List<Occurrence> events = const [],
}) async {
  final notifications = FakeNotificationScheduler();
  final container = await pumpApp(
    t,
    overrides: [
      ...baseOverrides(
        identity: FakeIdentityRepository(current: device()),
        notifications: notifications,
      ),
      familyModulesProvider.overrideWithValue(modules ?? familyModules),
      moduleSwitchesProvider.overrideWith((ref) => ref.watch(_switches)),
    ],
    tasks: _tasks(),
    school: _school(),
    calendar: FakeCalendarRepository(events),
  );
  return (container, notifications);
}

List<FamilyModule> _without(String id) => [
  for (final m in familyModules)
    if (m.id != id) m,
];

/// The morning summary of the day after tomorrow, at 07:00.
DateTime _summaryAt() => DateTime(_day(2).year, _day(2).month, _day(2).day, 7);

/// The packing reminder for the day after tomorrow: tomorrow at 19:00.
DateTime _packingAt() => DateTime(_day(1).year, _day(1).month, _day(1).day, 19);

bool _has(FakeNotificationScheduler n, String title, DateTime when) =>
    n.active.any((r) => r.title == title && r.when == when);

bool _hasSummary(FakeNotificationScheduler n) =>
    n.active.any((r) => r.when == _summaryAt());

void main() {
  testWidgets('with every module on, the chores and the packing are planned', (
    t,
  ) async {
    final (container, n) = await _pump(t);

    // The chore makes a summary on a day without appointments.
    expect(
      n.active.where((r) => r.when == _summaryAt()).map((r) => r.title),
      everyElement(contains('Aufgabe')),
    );
    expect(_hasSummary(n), isTrue);
    expect(_has(n, _de.reminderPackTitle, _packingAt()), isTrue);
    await unmountApp(t, container);
  });

  testWidgets('without the tasks the summary has no chores to count', (
    t,
  ) async {
    final (container, n) = await _pump(t, modules: _without('tasks'));

    expect(_hasSummary(n), isFalse);
    expect(_has(n, _de.reminderPackTitle, _packingAt()), isTrue);
    await unmountApp(t, container);
  });

  testWidgets('without the school there is no packing reminder', (t) async {
    final (container, n) = await _pump(t, modules: _without('school'));

    expect(n.active.any((r) => r.title == _de.reminderPackTitle), isFalse);
    expect(_hasSummary(n), isTrue);
    await unmountApp(t, container);
  });

  testWidgets('with every module off the appointments still remind', (t) async {
    final tomorrow = _day(1);
    final (container, n) = await _pump(
      t,
      modules: const [],
      events: [
        Occurrence(
          id: 'zahnarzt',
          eventId: 'e-zahnarzt',
          calendarId: 'cal',
          title: 'Zahnarzt',
          kind: EventKind.appointment,
          status: EventStatus.confirmed,
          importance: Importance.normal,
          allDay: false,
          start: DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 9),
          end: DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 10),
          localStartDate: tomorrow,
          localEndDate: tomorrow,
          localStarts: const TimeOfDay(hour: 9, minute: 0),
          attendeeIds: const [guardianId],
          reminderMinutes: 30,
        ),
      ],
    );

    expect(
      n.active.map((r) => (r.title, r.when)),
      unorderedEquals([
        (
          _de.reminderMorningEventsOnly(1),
          DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 7),
        ),
        (
          'Zahnarzt',
          DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 8, 30),
        ),
      ]),
    );
    await unmountApp(t, container);
  });

  testWidgets('a module switched off cancels what it had scheduled', (t) async {
    final (container, n) = await _pump(t);
    expect(_has(n, _de.reminderPackTitle, _packingAt()), isTrue);
    expect(_hasSummary(n), isTrue);
    final cancels = n.cancelPendingCalls;

    container.read(_switches.notifier).set({'school': false});
    await t.pumpAndSettle();
    expect(n.cancelPendingCalls, greaterThan(cancels));
    expect(n.active.any((r) => r.title == _de.reminderPackTitle), isFalse);
    expect(_hasSummary(n), isTrue);

    container.read(_switches.notifier).set({'school': false, 'tasks': false});
    await t.pumpAndSettle();
    expect(n.active, isEmpty);

    // Switched on again, both come back.
    container.read(_switches.notifier).set(const {});
    await t.pumpAndSettle();
    expect(_has(n, _de.reminderPackTitle, _packingAt()), isTrue);
    expect(_hasSummary(n), isTrue);
    await unmountApp(t, container);
  });

  testWidgets('a module adds to the summary and plans its own reminders', (
    t,
  ) async {
    final (container, n) = await _pump(
      t,
      modules: [..._without('tasks'), _marker()],
    );

    expect(n.active.where((r) => r.when == _summaryAt()).map((r) => r.title), [
      _de.reminderMorningTasksOnly(2),
    ]);
    expect(n.active.where((r) => r.title == 'Marker').map((r) => r.body), [
      guardianId,
    ]);
    await unmountApp(t, container);
  });

  group('Einstellungen → Benachrichtigungen', () {
    Future<ProviderContainer> page(
      WidgetTester t,
      List<FamilyModule> modules,
    ) async {
      final (container, _) = await _pump(t, modules: modules);
      // The old address of the page leads to the group.
      container.read(routerProvider).go(Routes.reminders);
      await t.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is SettingsGroupPage && w.group == SettingsGroup.notifications,
        ),
        findsOneWidget,
      );
      return container;
    }

    Finder row(String key) => find.byKey(ValueKey('setting-$key'));

    testWidgets('lists every reminder while the modules are on', (t) async {
      final container = await page(t, familyModules);
      for (final key in [
        'notify.morning_summary',
        'notify.event_reminder',
        'notify.packing_reminder',
        'notify.shopping_start',
      ]) {
        expect(row(key), findsOneWidget, reason: key);
      }
      await unmountApp(t, container);
    });

    testWidgets('leaves out the reminders of a module that is off', (t) async {
      final container = await page(t, const []);
      expect(row('notify.morning_summary'), findsOneWidget);
      expect(row('notify.event_reminder'), findsOneWidget);
      expect(row('notify.packing_reminder'), findsNothing);
      expect(row('notify.shopping_start'), findsNothing);
      await unmountApp(t, container);
    });
  });
}
