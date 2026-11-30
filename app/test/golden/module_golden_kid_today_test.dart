// A reference picture of "Mein Tag" of the kid home for every combination of the modules
// that show on it (issue #355, ADR-024): a thirteen-year-old chosen on the kids' tablet,
// 390 px wide, with the bar of the tabs. Update with:
//   flutter test --update-goldens test/golden/module_golden_kid_today_test.dart
import 'package:flutter/material.dart';

import '../support/module_golden.dart';
import '../support/module_matrix.dart';
import '../support/module_world.dart';

void main() {
  moduleGoldenSuite(
    kidTodayScreen,
    pump: (t, switches, locale, dark) async {
      final container = await pumpWorld(
        t,
        switches: switches,
        locale: locale,
        dark: dark,
        current: kidTablet(),
        size: const Size(390, 2150),
      );
      await chooseChild(t, anna);
      return container;
    },
  );
}
