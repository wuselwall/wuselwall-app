import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:wuselwall/core/text/fold.dart';

/// One ingredient of a starter dish: a key of the inventory with the amount to buy for
/// [StarterDish.servings] servings. [unit] is one of the bundle's units (`g`, `ml`, `pc`
/// for a count, `tbsp`, `tsp`, `can`, `clove`, `bunch`, `slice`, `pack`).
class StarterIngredient {
  const StarterIngredient({
    required this.key,
    required this.amount,
    required this.unit,
  });

  final String key;
  final double amount;
  final String unit;
}

/// A typical family dish of a country (specs/07 "Starter meals"): its name in one
/// language, what it is made with ([diet]: `meat`, `poultry`, `fish`, `vegetarian` or
/// `vegan`), what kind of dish it is ([kinds]), its picture and what to buy for it.
class StarterDish {
  StarterDish({
    required this.name,
    this.diet = '',
    this.kinds = const [],
    this.icon,
    this.ingredients = const [],
  }) : folded = fold(name);

  /// The servings every dish's amounts are written for.
  static const servings = 4;

  final String name;
  final String diet;
  final List<String> kinds;
  final String? icon;
  final List<StarterIngredient> ingredients;

  /// [name] as `fold` writes it: what the family's own meals are compared by.
  final String folded;

  /// Without meat and fish: vegetarian and vegan dishes.
  bool get meatless => diet == 'vegetarian' || diet == 'vegan';
}

/// The bundled starter meals (`assets/matching/starter_meals.json`, rendered by
/// scripts/starter-meals.mjs from dictionary/starter/): per country the typical family
/// dishes, most common first, in each of the app's languages, and the ingredient
/// inventory their recipes refer to.
class StarterMeals {
  const StarterMeals(this._countries, this._ingredients);

  factory StarterMeals.parse(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    final countries = json['countries'] as Map<String, dynamic>;
    final ingredients =
        json['ingredients'] as Map<String, dynamic>? ?? const {};
    return StarterMeals(
      {
        for (final MapEntry(key: country, value: body) in countries.entries)
          country: _country(body as Map<String, dynamic>),
      },
      {
        for (final MapEntry(key: key, value: body) in ingredients.entries)
          key: {
            for (final MapEntry(key: tag, value: name)
                in ((body as Map<String, dynamic>)['names']
                        as Map<String, dynamic>)
                    .entries)
              tag: name as String,
          },
      },
    );
  }

  static Map<String, List<StarterDish>> _country(Map<String, dynamic> body) {
    final dishes = body['dishes'] as List<dynamic>? ?? const [];
    return {
      for (final MapEntry(key: language, value: names)
          in (body['names'] as Map<String, dynamic>).entries)
        language: [
          for (final (i, name) in (names as List<dynamic>).indexed)
            _dish(
              name as String,
              i < dishes.length ? dishes[i] as Map<String, dynamic> : const {},
            ),
        ],
    };
  }

  static StarterDish _dish(String name, Map<String, dynamic> json) =>
      StarterDish(
        name: name,
        diet: json['diet'] as String? ?? '',
        kinds: [...?(json['kinds'] as List<dynamic>?)?.cast<String>()],
        icon: json['icon'] as String?,
        ingredients: [
          for (final row in json['ingredients'] as List<dynamic>? ?? const [])
            StarterIngredient(
              key: (row as List<dynamic>)[0] as String,
              amount: (row[1] as num).toDouble(),
              unit: row[2] as String,
            ),
        ],
      );

  static const empty = StarterMeals({}, {});

  final Map<String, Map<String, List<StarterDish>>> _countries;
  final Map<String, Map<String, String>> _ingredients;

  /// Whether the bundle has a list for [country] (`CH`).
  bool has(String country) => _countries.containsKey(country);

  /// The dishes of [country] in [language] (`de`), most common first; in German when
  /// the country has none in that language, nothing for an unknown country.
  List<StarterDish> dishes(String country, String language) {
    final byLanguage = _countries[country];
    return byLanguage?[language] ?? byLanguage?['de'] ?? const [];
  }

  /// What the ingredient [key] is called under the language tag [tag] (`de-CH`, `fr`):
  /// the regional German word where the inventory has one, else German for a German
  /// tag; German for a language the inventory lacks; the key itself when it is unknown.
  String ingredientName(String key, String tag) {
    final names = _ingredients[key];
    if (names == null) return key;
    return names[tag] ?? names[tag.split('-').first] ?? names['de'] ?? key;
  }
}

Future<StarterMeals>? _loaded;

/// Loads the bundle once; later calls share the same future. A failed load is forgotten
/// (the next call tries again) and shows no ideas.
Future<StarterMeals> loadStarterMeals() {
  final future = _loaded ??= rootBundle
      .loadString('assets/matching/starter_meals.json')
      .then(StarterMeals.parse);
  return future.catchError((Object _) {
    if (identical(_loaded, future)) _loaded = null;
    return StarterMeals.empty;
  });
}

/// How the bundle is loaded. The tests replace it (`test/flutter_test_config.dart`), as
/// they do for the starter catalogue: real I/O would add ideas to a sheet at random.
Future<StarterMeals> Function() starterMealsLoader = loadStarterMeals;
