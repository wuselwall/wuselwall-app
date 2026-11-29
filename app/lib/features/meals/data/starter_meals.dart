import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// The bundled starter meals (`assets/matching/starter_meals.json`, rendered by
/// scripts/starter-meals.mjs from dictionary/starter/meals.txt): per country the typical
/// family dishes, most common first, in each of the app's languages (specs/07 "Starter
/// meals").
class StarterMeals {
  const StarterMeals(this._countries);

  factory StarterMeals.parse(String source) {
    final countries =
        (jsonDecode(source) as Map<String, dynamic>)['countries']
            as Map<String, dynamic>;
    return StarterMeals({
      for (final MapEntry(key: country, value: languages) in countries.entries)
        country: {
          for (final MapEntry(key: language, value: names)
              in (languages as Map<String, dynamic>).entries)
            language: [
              for (final name in names as List<dynamic>) name as String,
            ],
        },
    });
  }

  static const empty = StarterMeals({});

  final Map<String, Map<String, List<String>>> _countries;

  /// Whether the bundle has a list for [country] (`CH`).
  bool has(String country) => _countries.containsKey(country);

  /// The dishes of [country] in [language] (`de`), most common first; in German when
  /// the country has none in that language, nothing for an unknown country.
  List<String> dishes(String country, String language) {
    final byLanguage = _countries[country];
    return byLanguage?[language] ?? byLanguage?['de'] ?? const [];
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
