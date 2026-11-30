// A reference picture of "Neuer Termin" for every combination of the modules that add a
// tile or a section to it (issue #355, ADR-024), 390 px wide. Update with:
//   flutter test --update-goldens test/golden/module_golden_new_event_test.dart
import 'package:flutter/material.dart';
import 'package:wuselwall/app/router.dart';

import '../support/module_golden.dart';
import '../support/module_matrix.dart';
import '../support/module_world.dart';

void main() {
  moduleGoldenSuite(
    newEventScreen,
    pump: (t, switches, locale, dark) async {
      final container = await pumpWorld(
        t,
        switches: switches,
        locale: locale,
        dark: dark,
        size: const Size(390, 2200),
      );
      await goTo(t, container, Routes.eventNew);
      return container;
    },
  );
}
