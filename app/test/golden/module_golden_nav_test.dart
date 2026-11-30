// A reference picture of the adult home's navigation for every combination of the modules
// that have a tab (issue #355, ADR-024): the bar of a phone (390 px wide) and the rail of
// a wide window (1280x900), each cropped to the navigation itself. Update with:
//   flutter test --update-goldens test/golden/module_golden_nav_test.dart
import '../support/module_golden.dart';
import '../support/module_matrix.dart';

void main() {
  moduleGoldenSuite(navBarScreen);
  moduleGoldenSuite(navRailScreen);
}
