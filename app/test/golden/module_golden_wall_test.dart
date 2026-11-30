// A reference picture of the wall (the week board) for every combination of the modules
// that show on it (issue #355, ADR-024), at 1280x800; and the wall with a child's detail
// open, where the school's timetable is. Update with:
//   flutter test --update-goldens test/golden/module_golden_wall_test.dart
import 'package:flutter/material.dart';

import '../support/module_golden.dart';
import '../support/module_matrix.dart';
import '../support/module_world.dart';

void main() {
  moduleGoldenSuite(
    wallScreen,
    pump: (t, switches, locale, dark) => pumpWorld(
      t,
      switches: switches,
      locale: locale,
      dark: dark,
      current: wallDevice(),
      size: const Size(1280, 800),
    ),
  );
  moduleGoldenSuite(
    wallChildScreen,
    pump: (t, switches, locale, dark) async {
      final container = await pumpWorld(
        t,
        switches: switches,
        locale: locale,
        dark: dark,
        current: wallDevice(),
        size: const Size(1280, 800),
      );
      await openWallChild(t, 'Anna');
      return container;
    },
  );
}
