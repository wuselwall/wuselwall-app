// A reference picture of "Mein Tag" of the kid home for every combination of the modules
// that show on it (issue #355, ADR-024): a thirteen-year-old chosen on the kids' tablet,
// 390 px wide, with the bar of the tabs. Update with:
//   flutter test --update-goldens test/golden/module_golden_kid_today_test.dart
import '../support/module_golden.dart';
import '../support/module_matrix.dart';

void main() {
  moduleGoldenSuite(kidTodayScreen);
}
