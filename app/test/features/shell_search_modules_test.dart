import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/demo/demo_repositories.dart';
import 'package:wuselwall/features/meals/domain/meal_models.dart';
import 'package:wuselwall/features/search/application/search_slots.dart';
import 'package:wuselwall/features/search/ui/search_page.dart';
import 'package:wuselwall/features/settings/data/household_settings_repository.dart';
import 'package:wuselwall/features/shopping/domain/shopping_item.dart';

import '../support/fake_meals.dart';
import '../support/fake_tasks.dart';
import '../support/fakes.dart';

// The search as a shell (ADR-024): the sections of the things the app holds come from
// the modules that are on, through `searchSourceSlot`; the appointments and the
// settings are the search's own.

final _de = lookupAppLocalizations(const Locale('de'));

/// The modules that add a section, by the section they add.
const _sectionOf = {
  'tasks': 'tasks',
  'meals': 'recipes',
  'shopping': 'shopping',
};

FakeTasksApi _tasks() => FakeTasksApi(
  tables: {
    'task_definitions': [definitionRow(id: 'd1', title: 'Wusel füttern')],
    'rewards': [
      {
        'id': 'r1',
        'title': 'Wusel-Plüschtier',
        'cost_points': 5,
        'requires_approval': true,
        'is_active': true,
      },
    ],
  },
);

FakeMealsRepository _meals() => FakeMealsRepository(
  recipes: const [
    Recipe(id: 'rc1', title: 'Wusel-Waffeln', servingsDefault: 4),
  ],
);

FakeShoppingRepository _shopping() => FakeShoppingRepository([
  ShoppingItem(
    id: 'i1',
    name: 'Wusel-Eis',
    quantity: null,
    checked: false,
    createdAt: DateTime(2026, 10, 11),
    listId: 'l1',
  ),
]);

FamilyModule _marker() => FamilyModule(
  id: 'marker',
  name: (_) => 'Marker',
  description: (_) => 'Marker',
  icon: Icons.extension,
  contributions: [
    // Between the recipes (20) and the shopping items (30).
    searchSourceSlot.add(
      SearchSource(
        id: 'marker',
        title: (_) => 'Marker-Abschnitt',
        find: (ref, query) => [
          ListTile(
            key: const ValueKey('search-marker-row'),
            title: Text('Marker: $query'),
          ),
        ],
      ),
      order: 25,
    ),
  ],
);

/// The adult home with something of every kind, with [modules] in the app.
Future<void> _pump(WidgetTester t, List<FamilyModule> modules) => pumpApp(
  t,
  overrides: [
    ...baseOverrides(
      identity: FakeIdentityRepository(current: device()),
      shopping: _shopping(),
    ),
    householdSettingsRepositoryProvider.overrideWithValue(
      DemoHouseholdSettingsRepository(),
    ),
    familyModulesProvider.overrideWithValue(modules),
  ],
  tasks: _tasks(),
  meals: _meals(),
);

Future<void> _search(WidgetTester t, String text) async {
  await _open(t);
  await _type(t, text);
}

Future<void> _open(WidgetTester t) async {
  await t.tap(find.byKey(const ValueKey('home-search')));
  await t.pumpAndSettle();
}

Future<void> _type(WidgetTester t, String text) async {
  await t.enterText(
    find.descendant(
      of: find.byKey(const ValueKey('search-field')),
      matching: find.byType(TextField),
    ),
    text,
  );
  await t.pump();
  await t.pump(searchDebounce);
  await t.pumpAndSettle();
}

Finder _section(String name) => find.byKey(ValueKey('search-section-$name'));

List<FamilyModule> _without(String id) => [
  for (final m in familyModules)
    if (m.id != id) m,
];

void main() {
  testWidgets('with every module on, each module has its section', (t) async {
    await _pump(t, familyModules);
    await _search(t, 'wusel');

    expect(_section('tasks'), findsOneWidget);
    expect(find.byKey(const ValueKey('search-chore-d1')), findsOneWidget);
    expect(find.byKey(const ValueKey('search-reward-r1')), findsOneWidget);
    expect(_section('recipes'), findsOneWidget);
    expect(find.byKey(const ValueKey('search-recipe-rc1')), findsOneWidget);
    expect(_section('shopping'), findsOneWidget);
    expect(find.byKey(const ValueKey('search-item-i1')), findsOneWidget);
    expect(_section('settings'), findsOneWidget);
  });

  for (final MapEntry(key: id, value: section) in _sectionOf.entries) {
    testWidgets('without $id its section is gone and the rest stays', (
      t,
    ) async {
      await _pump(t, _without(id));
      await _search(t, 'wusel');

      expect(_section(section), findsNothing);
      for (final other in _sectionOf.values.where((s) => s != section)) {
        expect(_section(other), findsOneWidget, reason: other);
      }
      expect(_section('settings'), findsOneWidget);
      // The others keep their order.
      final tops = [
        for (final s in [..._sectionOf.values, 'settings'])
          if (s != section) t.getTopLeft(_section(s)).dy,
      ];
      expect(tops, [...tops]..sort());
    });
  }

  testWidgets('with every module off the search still finds the settings', (
    t,
  ) async {
    await _pump(t, const []);
    await _open(t);
    expect(find.byKey(const ValueKey('search-intro')), findsOneWidget);

    await _type(t, 'wusel');
    for (final section in _sectionOf.values) {
      expect(_section(section), findsNothing, reason: section);
    }
    expect(_section('settings'), findsOneWidget);
    expect(find.text(_de.settingsTitle), findsWidgets);
  });

  testWidgets('a module\'s source shows at its place among the others', (
    t,
  ) async {
    await _pump(t, [...familyModules, _marker()]);
    await _search(t, 'wusel');

    expect(
      find.descendant(
        of: _section('marker'),
        matching: find.text('Marker-Abschnitt'),
      ),
      findsOneWidget,
    );
    expect(find.text('Marker: wusel'), findsOneWidget);
    double top(String s) => t.getTopLeft(_section(s)).dy;
    expect(top('recipes'), lessThan(top('marker')));
    expect(top('marker'), lessThan(top('shopping')));
  });
}
