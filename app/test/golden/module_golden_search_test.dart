// A reference picture of the search page for every combination of the modules that add a
// section to it (issue #355, ADR-024): the query "wusel" matches a chore and a reward, a
// recipe and a shopping item, 390 px wide. Update with:
//   flutter test --update-goldens test/golden/module_golden_search_test.dart
import 'package:flutter/material.dart';

import '../support/module_golden.dart';
import '../support/module_matrix.dart';
import '../support/module_world.dart';

void main() {
  moduleGoldenSuite(
    searchScreen,
    pump: (t, switches, locale, dark) async {
      final container = await pumpWorld(
        t,
        switches: switches,
        locale: locale,
        dark: dark,
        size: const Size(390, 1500),
      );
      await searchFor(t, 'wusel');
      return container;
    },
  );
}
