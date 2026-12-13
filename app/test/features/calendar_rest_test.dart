import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/core/ui/swipe_stepper.dart';
import 'package:wuselwall/features/calendar/application/calendar_providers.dart';
import 'package:wuselwall/l10n/generated/app_localizations_de.dart';

import '../support/fakes.dart';

/// Back to today (FR-1.25, specs/05): the day in view is kept only while the calendar
/// is in use.
final _de = AppLocalizationsDe();

DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

void main() {
  group('the calendar out of use', () {
    late ProviderContainer container;
    late CalendarViewNotifier nav;
    final start = DateTime.now();

    setUp(() {
      container = ProviderContainer();
      addTearDown(container.dispose);
      nav = container.read(calendarViewProvider.notifier);
      nav
        ..setMode(CalendarMode.week)
        ..next()
        ..next();
    });

    test('for more than half an hour shows today again, in the same view', () {
      final later = start.add(const Duration(minutes: 31));
      nav.shown(later);
      final view = container.read(calendarViewProvider);
      expect(view.anchor, _day(later));
      expect(view.mode, CalendarMode.week);
    });

    test('for less keeps the day in view', () {
      final before = container.read(calendarViewProvider).anchor;
      nav.shown(start.add(const Duration(minutes: 29)));
      expect(container.read(calendarViewProvider).anchor, before);
    });

    test('counts from the last look, not from the first', () {
      final before = container.read(calendarViewProvider).anchor;
      nav
        ..shown(start.add(const Duration(minutes: 20)))
        ..shown(start.add(const Duration(minutes: 45)));
      expect(container.read(calendarViewProvider).anchor, before);
    });

    test('a day opened from elsewhere stays when the calendar appears', () {
      nav.shown(start.subtract(const Duration(hours: 5)));
      final day = _day(start.add(const Duration(days: 40)));
      // The search opens a day, then the calendar comes on screen.
      nav
        ..openDay(day)
        ..shown();
      expect(container.read(calendarViewProvider).anchor, day);
    });
  });

  group('the calendar on screen', () {
    Future<ProviderContainer> open(WidgetTester t) async {
      final container = await pumpApp(
        t,
        size: const Size(390, 844),
        overrides: baseOverrides(
          identity: FakeIdentityRepository(current: device()),
        ),
      );
      await openTab(t, _de.calendarTitle);
      return container;
    }

    Future<void> swipeOn(WidgetTester t) async {
      await t.fling(find.byType(SwipeStepper), const Offset(-300, 0), 1000);
      await t.pumpAndSettle();
    }

    testWidgets('untouched for half an hour goes back to today', (t) async {
      final container = await open(t);
      final today = container.read(calendarViewProvider).anchor;
      await swipeOn(t);
      expect(container.read(calendarViewProvider).anchor, isNot(today));

      await t.pump(const Duration(minutes: 29));
      expect(container.read(calendarViewProvider).anchor, isNot(today));
      await t.pump(const Duration(minutes: 2));
      expect(container.read(calendarViewProvider).anchor, today);
    });

    testWidgets('a touch starts the half hour again', (t) async {
      final container = await open(t);
      final today = container.read(calendarViewProvider).anchor;
      await swipeOn(t);
      await t.pump(const Duration(minutes: 20));
      await t.tapAt(t.getCenter(find.byType(SwipeStepper)));
      await t.pump(const Duration(minutes: 20));
      expect(container.read(calendarViewProvider).anchor, isNot(today));
    });

    testWidgets('keeps the day through a short visit to another tab', (
      t,
    ) async {
      final container = await open(t);
      await swipeOn(t);
      final day = container.read(calendarViewProvider).anchor;
      await openTab(t, _de.todayTitle);
      await openTab(t, _de.calendarTitle);
      expect(container.read(calendarViewProvider).anchor, day);
    });
  });
}
