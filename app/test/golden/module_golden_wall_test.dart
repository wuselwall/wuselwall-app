// A reference picture of the wall (the week board) for every combination of the modules
// that show on it (issue #355, ADR-024), at 1280x800; and the wall with a child's detail
// open, where the school's timetable is. Update with:
//   flutter test --update-goldens test/golden/module_golden_wall_test.dart
import '../support/module_golden.dart';
import '../support/module_matrix.dart';

void main() {
  moduleGoldenSuite(wallScreen);
  moduleGoldenSuite(wallChildScreen);
}
