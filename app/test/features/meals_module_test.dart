import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/demo/demo_repositories.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/home/application/home_tab.dart';
import 'package:wuselwall/features/meals/application/meals_providers.dart';
import 'package:wuselwall/features/meals/data/meals_repository.dart';
import 'package:wuselwall/features/meals/domain/meal_models.dart';
import 'package:wuselwall/features/rituals/ui/meal_wish_widgets.dart';
import 'package:wuselwall/features/settings/data/household_settings_repository.dart';

import '../support/fake_meals.dart';
import '../support/fakes.dart';

/// The meal plan as a module (ADR-024): what it does while it, the shopping list or the
/// rituals are switched off.

/// The Monday of this week plus [offset] days, at midnight.
DateTime _dayOf(int offset) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day - (now.weekday - 1) + offset);
}

/// Counts every read, so a test can tell that nobody asked the server.
class _CountingMeals extends FakeMealsRepository {
  _CountingMeals({super.entries});

  var reads = 0;

  @override
  Future<Result<List<MealEntry>>> entries({
    required DateTime from,
    required DateTime to,
  }) {
    reads++;
    return super.entries(from: from, to: to);
  }

  @override
  Future<Result<List<Recipe>>> recipes() {
    reads++;
    return super.recipes();
  }

  @override
  Future<Result<List<MealHistoryEntry>>> history() {
    reads++;
    return super.history();
  }
}

/// Pizza-Freitag on this week's Friday, a tradition carrying its meal (specs/27).
FakeCalendarRepository _pizzaFriday() {
  final friday = _dayOf(4);
  return FakeCalendarRepository(
    [
      Occurrence(
        id: 'pizza-friday',
        eventId: 'pizza',
        calendarId: 'c',
        title: 'Pizza-Freitag',
        kind: EventKind.appointment,
        status: EventStatus.confirmed,
        importance: Importance.key,
        allDay: true,
        start: friday,
        end: friday,
        localStartDate: friday,
        localEndDate: friday,
        isRecurring: true,
        iconKey: 'pizza',
        tradition: true,
      ),
    ],
    {
      'pizza': CalendarEvent(
        id: 'pizza',
        title: 'Pizza-Freitag',
        kind: EventKind.appointment,
        isAllDay: true,
        startDate: friday,
        endDate: friday,
        rrule: 'FREQ=WEEKLY',
        tradition: true,
        traditionMeal: const TraditionMeal(
          slot: 'dinner',
          freeText: 'Pizza',
          title: 'Pizza',
        ),
      ),
    },
  );
}

/// Anna's wish, planned on Tuesday's dinner.
final _wished = MealEntry(
  id: 'e-wish',
  onDate: _dayOf(1),
  slot: PlanSlot.dinner,
  freeText: 'Spaghetti',
  title: 'Spaghetti',
  wishedBy: kidId,
);

Future<void> _pumpMeals(
  WidgetTester t, {
  Map<String, bool> switches = const {},
  FakeMealsRepository? meals,
}) async {
  final container = await pumpApp(
    t,
    overrides: [
      ...baseOverrides(identity: FakeIdentityRepository(current: device())),
      householdSettingsRepositoryProvider.overrideWithValue(
        DemoHouseholdSettingsRepository(),
      ),
      moduleSwitchesProvider.overrideWithValue(switches),
    ],
    meals: meals ?? FakeMealsRepository(entries: [_wished]),
    calendar: _pizzaFriday(),
  );
  container.read(homeTabProvider.notifier).select(HomeTab.meals);
  await t.pumpAndSettle();
}

void main() {
  test('with the meal plan off, its reads answer nothing and never ask the '
      'server', () async {
    final repo = _CountingMeals(entries: [_wished]);
    final container = ProviderContainer(
      overrides: [
        moduleSwitchesProvider.overrideWithValue({'meals': false}),
        mealsRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);

    expect(
      await container.read(mealEntriesProvider(_dayOf(0)).future),
      isEmpty,
    );
    expect(await container.read(recipesProvider.future), isEmpty);
    expect(await container.read(mealHistoryProvider.future), isEmpty);
    expect(repo.reads, 0);
  });

  testWidgets('with the shopping list on, the plan offers to fill it', (
    t,
  ) async {
    await _pumpMeals(t);
    expect(find.text('Einkaufsliste füllen'), findsOneWidget);
  });

  testWidgets('with the shopping list off, the plan works without it', (
    t,
  ) async {
    await _pumpMeals(t, switches: {'shopping': false});
    expect(find.text('Einkaufsliste füllen'), findsNothing);
    expect(find.text('Rezepte'), findsOneWidget);
    expect(find.text('Spaghetti'), findsOneWidget);
  });

  testWidgets('with the rituals on, the plan shows wishes and traditions', (
    t,
  ) async {
    await _pumpMeals(t);
    expect(find.byType(MealWishTray), findsOneWidget);
    expect(find.text('Wunsch von Anna'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Pizza'), findsOneWidget);
  });

  testWidgets('with the rituals off, no wish and no tradition is shown', (
    t,
  ) async {
    await _pumpMeals(t, switches: {'rituals': false});
    expect(find.byType(MealWishTray), findsNothing);
    expect(find.text('Wunsch von Anna'), findsNothing);
    expect(find.widgetWithText(ActionChip, 'Pizza'), findsNothing);
    // The wished meal itself stays on the plan.
    expect(find.text('Spaghetti'), findsOneWidget);
  });
}
