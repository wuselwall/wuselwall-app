// A reference picture of "Neuer Termin" for every combination of the modules that add a
// tile or a section to it (issue #355, ADR-024), 390 px wide. Update with:
//   flutter test --update-goldens test/golden/module_golden_new_event_test.dart
import '../support/module_golden.dart';
import '../support/module_matrix.dart';

void main() {
  moduleGoldenSuite(newEventScreen);
}
