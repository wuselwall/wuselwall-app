// A reference picture of the top page of Einstellungen (Advanced view) for every
// combination of the modules that have a group there (issue #355, ADR-024), 390 px wide.
// Update with:
//   flutter test --update-goldens test/golden/module_golden_settings_test.dart
import '../support/module_golden.dart';
import '../support/module_matrix.dart';

void main() {
  moduleGoldenSuite(settingsScreen);
}
