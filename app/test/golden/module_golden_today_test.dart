// A reference picture of Heute (the adult Today tab) for every combination of the modules
// that show on it (issue #355, ADR-024), German, light, at 390 px wide and tall enough
// for the whole page. Update with:
//   flutter test --update-goldens test/golden/module_golden_today_test.dart
import 'package:flutter/material.dart';

import '../support/module_golden.dart';
import '../support/module_matrix.dart';
import '../support/module_world.dart';

void main() {
  moduleGoldenSuite(
    todayScreen,
    pump: (t, switches, locale, dark) => pumpWorld(
      t,
      switches: switches,
      locale: locale,
      dark: dark,
      size: const Size(390, 2000),
    ),
  );
}
