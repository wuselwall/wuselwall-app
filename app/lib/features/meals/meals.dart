/// The public file of the meal plan (Essen), the module `meals` (ADR-024): what another
/// module that names `meals` under `uses` may import from it, and nothing else. Today the
/// rituals do.
///
/// An import of any other file of this module from another module fails
/// `scripts/module-boundaries.test.mjs`; a new need adds a name here.
library;

export 'package:wuselwall/features/meals/application/meals_providers.dart'
    show
        entryAt,
        mealEntriesProvider,
        mealHistoryProvider,
        newDishIdeasProvider,
        recipesProvider,
        warmSlotProvider,
        warmSlotsProvider;
export 'package:wuselwall/features/meals/application/meals_slots.dart'
    show MealsPlanDay, mealsDaySlot, mealsEntryMarkSlot, mealsWeekHeaderSlot;
export 'package:wuselwall/features/meals/data/meals_repository.dart'
    show mealsRepositoryProvider;
export 'package:wuselwall/features/meals/data/starter_meals.dart'
    show StarterDish;
export 'package:wuselwall/features/meals/domain/meal_icons.dart'
    show mealIconAsset, mealIconKeys, mealIconName;
export 'package:wuselwall/features/meals/domain/meal_ideas.dart'
    show mealIdeasPage;
export 'package:wuselwall/features/meals/domain/meal_models.dart'
    show MealEntry, MealHistoryEntry, PlanSlot, Recipe;
export 'package:wuselwall/features/meals/domain/meal_suggestions.dart'
    show suggestMeals;
export 'package:wuselwall/features/meals/ui/meals_format.dart' show MealsFormat;
