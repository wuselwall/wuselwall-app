import 'package:wuselwall/core/text/fold.dart';
import 'package:wuselwall/features/meals/data/starter_meals.dart';
import 'package:wuselwall/features/meals/domain/meal_models.dart';

// The starter meals (specs/07 "Starter meals"): typical family dishes of the family's
// country, offered beside the family's own history so that no meal plan starts empty.

/// How many ideas the editor shows at a time.
const mealIdeaCount = 6;

/// The country whose dishes a family sees: the family's own ([familyCountry], from
/// `household.region`) when [hasCountry] knows it, a neighbour that cooks alike for a
/// few small ones, otherwise the home country of the app's language.
String starterMealsCountry({
  required String? familyCountry,
  required String languageCode,
  required bool Function(String country) hasCountry,
}) {
  final country = familyCountry?.toUpperCase();
  if (country != null) {
    if (hasCountry(country)) return country;
    final neighbour = switch (country) {
      'LI' => 'CH',
      'IE' => 'GB',
      _ => null,
    };
    if (neighbour != null && hasCountry(neighbour)) return neighbour;
  }
  return switch (languageCode) {
    'en' => 'GB',
    'fr' => 'FR',
    'es' => 'ES',
    _ => 'DE',
  };
}

/// Whether [slot] is a meal the dishes fit: they are warm main meals, not a breakfast
/// and not a snack.
bool starterMealsFit(PlanSlot slot) =>
    slot == PlanSlot.lunch || slot == PlanSlot.dinner;

/// What the ideas can be narrowed to: what the dish is made with.
enum DishFilter {
  vegetarian,
  meat,
  poultry,
  fish;

  /// Whether [dish] passes. Vegetarian takes the vegan dishes too.
  bool admits(StarterDish dish) => switch (this) {
    vegetarian => dish.meatless,
    meat => dish.diet == 'meat',
    poultry => dish.diet == 'poultry',
    fish => dish.diet == 'fish',
  };
}

/// The dishes of [dishes] (most common first) a family may still be told about: none
/// whose folded name is in [known], the family's own meals, and with a [filter] only
/// those it admits.
List<StarterDish> unknownDishes(
  List<StarterDish> dishes,
  Iterable<String> known, {
  DishFilter? filter,
}) {
  final folded = {for (final k in known) fold(k)};
  return [
    for (final d in dishes)
      if (!folded.contains(d.folded) && (filter?.admits(d) ?? true)) d,
  ];
}

/// The [count] ideas of [page] (0 for the most common), from [dishes] in their order.
/// Past the last page it starts again, so "other ideas" never runs dry; a last page
/// with fewer dishes is shown as it is.
List<StarterDish> mealIdeasPage(
  List<StarterDish> dishes,
  int page, {
  int count = mealIdeaCount,
}) {
  if (dishes.isEmpty || count <= 0) return const [];
  final pages = (dishes.length / count).ceil();
  final start = (page % pages) * count;
  return dishes.skip(start).take(count).toList();
}

/// The dishes of [dishes] that match what is typed, at most [limit]: a name that starts
/// with [query] before one with a word that does, before one that contains it; equal
/// scores keep their order. Nothing without a query.
List<StarterDish> matchingDishes(
  List<StarterDish> dishes,
  String query, {
  int limit = 5,
}) {
  final q = fold(query.trim());
  if (q.isEmpty || limit <= 0) return const [];
  int? score(String folded) {
    if (folded.startsWith(q)) return 0;
    if (folded.split(RegExp(r'[\s\-/]+')).any((w) => w.startsWith(q))) return 1;
    if (folded.contains(q)) return 2;
    return null;
  }

  final scored = <(int, int, StarterDish)>[
    for (final (i, d) in dishes.indexed)
      if (score(d.folded) case final s?) (s, i, d),
  ]..sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
  return [for (final s in scored.take(limit)) s.$3];
}

/// An amount as a person writes it: "2", "0.5", never "2.0".
String starterAmount(double amount) => amount == amount.roundToDouble()
    ? amount.round().toString()
    : amount.toString();
