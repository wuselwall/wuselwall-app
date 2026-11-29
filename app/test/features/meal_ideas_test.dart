import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/features/meals/data/starter_meals.dart';
import 'package:wuselwall/features/meals/domain/meal_ideas.dart';
import 'package:wuselwall/features/meals/domain/meal_models.dart';

void main() {
  final bundle = StarterMeals.parse(
    '{"version":1,"countries":{'
    '"DE":{"de":["Spaghetti Bolognese","Schnitzel"],"en":["Spaghetti bolognese","Schnitzel"]},'
    '"CH":{"de":["Älplermagronen","Rösti"],"fr":["Macaronis du chalet","Rösti"]},'
    '"GB":{"en":["Fish fingers"]},"FR":{"fr":["Gratin dauphinois"]},"ES":{"es":["Tortilla"]}}}',
  );

  group('the bundle', () {
    test('gives a country its dishes in the language asked for', () {
      expect(bundle.dishes('CH', 'fr'), ['Macaronis du chalet', 'Rösti']);
      expect(bundle.dishes('CH', 'de').first, 'Älplermagronen');
    });

    test('falls back to German, and has nothing for an unknown country', () {
      expect(bundle.dishes('CH', 'es'), ['Älplermagronen', 'Rösti']);
      expect(bundle.dishes('SE', 'de'), isEmpty);
      expect(StarterMeals.empty.dishes('DE', 'de'), isEmpty);
    });
  });

  group('starterMealsCountry', () {
    String of(String? country, String language) => starterMealsCountry(
      familyCountry: country,
      languageCode: language,
      hasCountry: bundle.has,
    );

    test('is the family\'s country whatever the language', () {
      expect(of('CH', 'fr'), 'CH');
      expect(of('ch', 'en'), 'CH');
      expect(of('DE', 'es'), 'DE');
    });

    test('takes a neighbour for Liechtenstein and Ireland', () {
      expect(of('LI', 'de'), 'CH');
      expect(of('IE', 'en'), 'GB');
    });

    test('without a region or a list, is the home of the language', () {
      expect(of(null, 'de'), 'DE');
      expect(of(null, 'en'), 'GB');
      expect(of(null, 'fr'), 'FR');
      expect(of(null, 'es'), 'ES');
      expect(of('SE', 'en'), 'GB');
      expect(of(null, 'pt'), 'DE');
    });
  });

  test('the dishes fit lunch and dinner only', () {
    expect(starterMealsFit(PlanSlot.lunch), isTrue);
    expect(starterMealsFit(PlanSlot.dinner), isTrue);
    expect(starterMealsFit(PlanSlot.breakfast), isFalse);
    expect(starterMealsFit(PlanSlot.snack), isFalse);
  });

  test('a dish the family knows is not offered, however it is written', () {
    expect(
      unknownDishes(
        ['Rösti', 'Älplermagronen', 'Pizza'],
        ['roesti', 'PIZZA', 'Suppe'],
      ),
      ['Älplermagronen'],
    );
  });

  group('mealIdeasPage', () {
    final dishes = [for (var i = 1; i <= 14; i++) 'D$i'];

    test('shows six at a time, the most common first', () {
      expect(mealIdeasPage(dishes, 0), ['D1', 'D2', 'D3', 'D4', 'D5', 'D6']);
      expect(mealIdeasPage(dishes, 1).first, 'D7');
    });

    test('ends with a short page and starts again', () {
      expect(mealIdeasPage(dishes, 2), ['D13', 'D14']);
      expect(mealIdeasPage(dishes, 3), mealIdeasPage(dishes, 0));
    });

    test('has nothing to show from nothing', () {
      expect(mealIdeasPage(const [], 4), isEmpty);
    });
  });

  group('matchingDishes', () {
    final dishes = [
      'Kartoffelsalat',
      'Spaghetti Bolognese',
      'Bratkartoffeln',
      'Käsespätzle',
      'Salat mit Ei',
    ];

    test('ranks a start before a word start before a part', () {
      expect(matchingDishes(dishes, 'sa'), ['Salat mit Ei', 'Kartoffelsalat']);
      expect(matchingDishes(dishes, 'bo'), ['Spaghetti Bolognese']);
    });

    test('folds umlauts and case, and keeps to the limit', () {
      expect(matchingDishes(dishes, 'KAESE'), ['Käsespätzle']);
      expect(matchingDishes(dishes, 'kartoffel', limit: 1), ['Kartoffelsalat']);
    });

    test('offers nothing without a query', () {
      expect(matchingDishes(dishes, '  '), isEmpty);
    });
  });
}
