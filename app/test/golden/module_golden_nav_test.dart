// A reference picture of the adult home's navigation for every combination of the modules
// that have a tab (issue #355, ADR-024): the bar of a phone (390 px wide) and the rail of
// a wide window (1280x900), each cropped to the navigation itself. Update with:
//   flutter test --update-goldens test/golden/module_golden_nav_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/module_golden.dart';
import '../support/module_matrix.dart';
import '../support/module_world.dart';

void main() {
  moduleGoldenSuite(
    navBarScreen,
    pump: (t, switches, locale, dark) => pumpWorld(
      t,
      switches: switches,
      locale: locale,
      dark: dark,
      size: const Size(390, 844),
    ),
    capture: (t, file) =>
        expectCroppedGolden(t, t.getRect(find.byType(NavigationBar)), file),
  );
  moduleGoldenSuite(
    navRailScreen,
    pump: (t, switches, locale, dark) => pumpWorld(
      t,
      switches: switches,
      locale: locale,
      dark: dark,
      size: const Size(1280, 900),
    ),
    capture: (t, file) =>
        expectCroppedGolden(t, t.getRect(find.byType(NavigationRail)), file),
  );
}
