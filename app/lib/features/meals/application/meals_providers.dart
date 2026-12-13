import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/core/realtime/household_channel.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/meals/data/meals_repository.dart';
import 'package:wuselwall/features/meals/data/starter_meals.dart';
import 'package:wuselwall/features/meals/domain/meal_ideas.dart';
import 'package:wuselwall/features/meals/domain/meal_models.dart';
import 'package:wuselwall/features/settings/application/app_locale_provider.dart';
import 'package:wuselwall/features/settings/application/household_settings_providers.dart';
import 'package:wuselwall/features/settings/domain/household_setting.dart';

/// Monday of the week containing [day], at midnight.
DateTime mondayOf(DateTime day) =>
    DateTime(day.year, day.month, day.day - (day.weekday - 1));

/// The week on screen, as its Monday. Shared by the section's toolbar and its grid.
class MealsWeekNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => mondayOf(DateTime.now());

  void shift(int weeks) =>
      state = DateTime(state.year, state.month, state.day + 7 * weeks);

  void today() => state = mondayOf(DateTime.now());
}

final mealsWeekProvider = NotifierProvider<MealsWeekNotifier, DateTime>(
  MealsWeekNotifier.new,
);

/// Whether the family has the meal plan on (ADR-024). While it is off, the providers
/// below answer with nothing and never ask the server.
bool _mealsOn(Ref ref) => ref.watch(moduleOnProvider('meals'));

/// The week's entries, from Monday to Sunday. Refetched on the `meals` topic.
final mealEntriesProvider = FutureProvider.autoDispose
    .family<List<MealEntry>, DateTime>((ref, weekStart) async {
      if (!_mealsOn(ref)) return const [];
      _refreshOnMeals(ref);
      final to = DateTime(weekStart.year, weekStart.month, weekStart.day + 6);
      return (await ref
              .watch(mealsRepositoryProvider)
              .entries(from: weekStart, to: to))
          .unwrap();
    });

/// Every recipe of the household with its ingredients. Refetched on the `meals` topic.
final recipesProvider = FutureProvider.autoDispose<List<Recipe>>((ref) async {
  if (!_mealsOn(ref)) return const [];
  _refreshOnMeals(ref);
  return (await ref.watch(mealsRepositoryProvider).recipes()).unwrap();
});

/// The household's meal history for the editor's suggestions. Refetched on the `meals`
/// topic. The editor treats a failure as no suggestions.
final mealHistoryProvider = FutureProvider.autoDispose<List<MealHistoryEntry>>((
  ref,
) async {
  if (!_mealsOn(ref)) return const [];
  _refreshOnMeals(ref);
  return (await ref.watch(mealsRepositoryProvider).history()).unwrap();
});

final starterMealsProvider = FutureProvider<StarterMeals>(
  (ref) => starterMealsLoader(),
);

/// The typical family dishes of the family's country in the app's language, most common
/// first (specs/07 "Starter meals"); nothing while the bundle loads.
final starterDishesProvider = Provider<List<StarterDish>>((ref) {
  final bundle = ref.watch(starterMealsProvider).value;
  if (bundle == null) return const [];
  final language = ref.watch(appLocaleProvider).languageCode;
  return bundle.dishes(
    starterMealsCountry(
      familyCountry: ref.watch(householdCountryProvider),
      languageCode: language,
      hasCountry: bundle.has,
    ),
    language,
  );
});

/// The country's typical dishes the family neither cooks nor keeps as a recipe yet: what
/// a meal or a wish is chosen from without typing. Most common first.
final newDishIdeasProvider = Provider.autoDispose<List<StarterDish>>(
  (ref) => unknownDishes(ref.watch(starterDishesProvider), [
    for (final m
        in ref.watch(mealHistoryProvider).value ?? const <MealHistoryEntry>[])
      m.title,
    for (final r in ref.watch(recipesProvider).value ?? const <Recipe>[])
      r.title,
  ]),
);

void _refreshOnMeals(Ref ref) {
  final householdId = ref.watch(deviceProvider).value?.householdId;
  if (householdId != null) {
    refreshOnInvalidation(ref, householdId: householdId, topic: 'meals');
  }
}

/// Which slots of [day] are warm meals (specs/21 `meals.warm_meal.*`), in the day's
/// order: lunch, dinner, both or none. On Monday to Friday the school-day setting, at
/// weekends the free-day one. The household's setting wins; without it, the curated
/// defaults (dinner, lunch). The server, not the app, knows about holidays; the wall
/// uses the same settings.
List<PlanSlot> warmSlotsOf(DateTime day, List<SettingEntry> settings) {
  final schoolDay = day.weekday <= DateTime.friday;
  final entry = resolveSetting(
    settings,
    schoolDay ? 'meals.warm_meal.school_day' : 'meals.warm_meal.free_day',
  );
  final value = entry?.value ?? entry?.defaultValue;
  return switch (value) {
    'lunch' => const [PlanSlot.lunch],
    'dinner' => const [PlanSlot.dinner],
    'both' => const [PlanSlot.lunch, PlanSlot.dinner],
    'none' => const [],
    _ => [if (schoolDay) PlanSlot.dinner else PlanSlot.lunch],
  };
}

/// The one meal of [day] that what needs a single meal goes to (a wish, the
/// Tischfrage): the warm one, and the dinner when both or neither are warm.
PlanSlot warmSlotOf(DateTime day, List<SettingEntry> settings) {
  final slots = warmSlotsOf(day, settings);
  return slots.length == 1 ? slots.single : PlanSlot.dinner;
}

/// The warm slots of [day] under the household's settings ([warmSlotsOf]).
final warmSlotsProvider = Provider.family<List<PlanSlot>, DateTime>((ref, day) {
  final settings = ref.watch(householdSettingsProvider).value ?? const [];
  return warmSlotsOf(day, settings);
});

/// The main meal of [day] under the household's settings ([warmSlotOf]).
final warmSlotProvider = Provider.family<PlanSlot, DateTime>((ref, day) {
  final settings = ref.watch(householdSettingsProvider).value ?? const [];
  return warmSlotOf(day, settings);
});

/// The entry in [entries] for [day] and [slot], if any.
MealEntry? entryAt(Iterable<MealEntry> entries, DateTime day, PlanSlot slot) =>
    entries
        .where(
          (e) =>
              e.slot == slot &&
              e.onDate.year == day.year &&
              e.onDate.month == day.month &&
              e.onDate.day == day.day,
        )
        .firstOrNull;
