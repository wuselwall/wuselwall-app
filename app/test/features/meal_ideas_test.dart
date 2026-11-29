import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/features/meals/data/starter_meals.dart';
import 'package:wuselwall/features/meals/domain/meal_ideas.dart';
import 'package:wuselwall/features/meals/domain/meal_models.dart';

List<StarterDish> named(List<String> names) => [
  for (final n in names) StarterDish(name: n),
];

List<String> names(List<StarterDish> dishes) => [
  for (final d in dishes) d.name,
];

void main() {
  final bundle = StarterMeals.parse(
    '{"version":2,"ingredients":{'
    '"carrot":{"category":"produce","names":{"de":"Karotten","de-CH":"Rüebli","en":"carrots","fr":"carottes","es":"zanahorias"}},'
    '"minced_beef":{"category":"meat_fish","names":{"de":"Rinderhackfleisch","en":"minced beef"}}},'
    '"countries":{'
    '"DE":{"names":{"de":["Spaghetti Bolognese","Schnitzel"],"en":["Spaghetti bolognese","Schnitzel"]},'
    '"dishes":[{"diet":"meat","kinds":["pasta","kids"],"icon":"pasta","ingredients":[["minced_beef",500,"g"],["carrot",1,"pc"]]},'
    '{"diet":"meat","kinds":[],"icon":"meat","ingredients":[]}]},'
    '"CH":{"names":{"de":["Älplermagronen","Rösti"],"fr":["Macaronis du chalet","Rösti"]},'
    '"dishes":[{"diet":"vegetarian","kinds":["pasta"],"icon":"pasta","ingredients":[]},{"diet":"vegan","kinds":[],"icon":"potato","ingredients":[]}]},'
    '"GB":{"names":{"en":["Fish fingers"]},"dishes":[{"diet":"fish","kinds":[],"icon":"fish","ingredients":[]}]},'
    '"FR":{"names":{"fr":["Gratin dauphinois"]}},"ES":{"names":{"es":["Tortilla"]}}}}',
  );

  group('the bundle', () {
    test('gives a country its dishes in the language asked for', () {
      expect(names(bundle.dishes('CH', 'fr')), [
        'Macaronis du chalet',
        'Rösti',
      ]);
      expect(bundle.dishes('CH', 'de').first.name, 'Älplermagronen');
    });

    test('falls back to German, and has nothing for an unknown country', () {
      expect(names(bundle.dishes('CH', 'es')), ['Älplermagronen', 'Rösti']);
      expect(bundle.dishes('SE', 'de'), isEmpty);
      expect(StarterMeals.empty.dishes('DE', 'de'), isEmpty);
    });

    test(
      'a dish carries its tags, picture and ingredients in every language',
      () {
        for (final language in ['de', 'en']) {
          final dish = bundle.dishes('DE', language).first;
          expect(dish.diet, 'meat');
          expect(dish.kinds, ['pasta', 'kids']);
          expect(dish.icon, 'pasta');
          expect(dish.ingredients.map((i) => (i.key, i.amount, i.unit)), [
            ('minced_beef', 500.0, 'g'),
            ('carrot', 1.0, 'pc'),
          ]);
        }
      },
    );

    test('a country without recipes still has its dishes', () {
      final dish = bundle.dishes('FR', 'fr').single;
      expect(dish.name, 'Gratin dauphinois');
      expect(dish.ingredients, isEmpty);
      expect(dish.icon, isNull);
    });

    test(
      'names an ingredient in the regional word, the language, or German',
      () {
        expect(bundle.ingredientName('carrot', 'de-CH'), 'Rüebli');
        expect(bundle.ingredientName('carrot', 'de-AT'), 'Karotten');
        expect(bundle.ingredientName('carrot', 'fr'), 'carottes');
        expect(bundle.ingredientName('minced_beef', 'es'), 'Rinderhackfleisch');
        expect(bundle.ingredientName('unknown_thing', 'de'), 'unknown_thing');
      },
    );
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
      names(
        unknownDishes(named(['Rösti', 'Älplermagronen', 'Pizza']), [
          'roesti',
          'PIZZA',
          'Suppe',
        ]),
      ),
      ['Älplermagronen'],
    );
  });

  group('the filter', () {
    final dishes = [
      StarterDish(name: 'Schnitzel', diet: 'meat'),
      StarterDish(name: 'Hähnchen', diet: 'poultry'),
      StarterDish(name: 'Lachs', diet: 'fish'),
      StarterDish(name: 'Käsespätzle', diet: 'vegetarian'),
      StarterDish(name: 'Gemüsecurry', diet: 'vegan'),
    ];
    List<String> only(DishFilter f) =>
        names(unknownDishes(dishes, const [], filter: f));

    test('keeps the dishes made with one thing', () {
      expect(only(DishFilter.meat), ['Schnitzel']);
      expect(only(DishFilter.poultry), ['Hähnchen']);
      expect(only(DishFilter.fish), ['Lachs']);
    });

    test('counts vegan dishes as vegetarian', () {
      expect(only(DishFilter.vegetarian), ['Käsespätzle', 'Gemüsecurry']);
    });

    test('without one keeps every dish', () {
      expect(unknownDishes(dishes, const []), hasLength(5));
    });
  });

  group('mealIdeasPage', () {
    final dishes = named([for (var i = 1; i <= 14; i++) 'D$i']);

    test('shows six at a time, the most common first', () {
      expect(names(mealIdeasPage(dishes, 0)), [
        'D1',
        'D2',
        'D3',
        'D4',
        'D5',
        'D6',
      ]);
      expect(mealIdeasPage(dishes, 1).first.name, 'D7');
    });

    test('ends with a short page and starts again', () {
      expect(names(mealIdeasPage(dishes, 2)), ['D13', 'D14']);
      expect(names(mealIdeasPage(dishes, 3)), names(mealIdeasPage(dishes, 0)));
    });

    test('has nothing to show from nothing', () {
      expect(mealIdeasPage(const [], 4), isEmpty);
    });
  });

  group('matchingDishes', () {
    final dishes = named([
      'Kartoffelsalat',
      'Spaghetti Bolognese',
      'Bratkartoffeln',
      'Käsespätzle',
      'Salat mit Ei',
    ]);
    List<String> match(String q, {int limit = 5}) =>
        names(matchingDishes(dishes, q, limit: limit));

    test('ranks a start before a word start before a part', () {
      expect(match('sa'), ['Salat mit Ei', 'Kartoffelsalat']);
      expect(match('bo'), ['Spaghetti Bolognese']);
    });

    test('folds umlauts and case, and keeps to the limit', () {
      expect(match('KAESE'), ['Käsespätzle']);
      expect(match('kartoffel', limit: 1), ['Kartoffelsalat']);
    });

    test('offers nothing without a query', () {
      expect(match('  '), isEmpty);
    });
  });

  test('an amount is written as a person writes it', () {
    expect(starterAmount(2), '2');
    expect(starterAmount(0.5), '0.5');
    expect(starterAmount(1000), '1000');
  });
}
