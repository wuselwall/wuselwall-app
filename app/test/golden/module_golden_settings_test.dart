// A reference picture of the top page of Einstellungen (Advanced view) for every
// combination of the modules that have a group there (issue #355, ADR-024), 390 px wide.
// Update with:
//   flutter test --update-goldens test/golden/module_golden_settings_test.dart
import 'package:flutter/material.dart';
import 'package:wuselwall/app/router.dart';

import '../support/module_golden.dart';
import '../support/module_matrix.dart';
import '../support/module_screens.dart';
import '../support/module_world.dart';

void main() {
  moduleGoldenSuite(
    settingsScreen,
    modules: derivedSettingsModules(),
    pump: (t, switches, locale, dark) async {
      final container = await pumpWorld(
        t,
        switches: switches,
        locale: locale,
        dark: dark,
        size: const Size(390, 1500),
      );
      await goTo(t, container, Routes.settings);
      return container;
    },
  );
}
