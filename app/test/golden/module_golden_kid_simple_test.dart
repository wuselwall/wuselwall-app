// A reference picture of the simple view of a child under twelve for every combination of
// the modules that show on it (issue #355, ADR-024): an eight-year-old chosen on the kids'
// tablet, 390 px wide. Update with:
//   flutter test --update-goldens test/golden/module_golden_kid_simple_test.dart
import 'package:flutter/material.dart';

import '../support/module_golden.dart';
import '../support/module_matrix.dart';
import '../support/module_world.dart';

void main() {
  moduleGoldenSuite(
    kidSimpleScreen,
    pump: (t, switches, locale, dark) async {
      final container = await pumpWorld(
        t,
        switches: switches,
        locale: locale,
        dark: dark,
        current: kidTablet(),
        size: const Size(390, 1900),
      );
      await chooseChild(t, lena);
      return container;
    },
  );
}
