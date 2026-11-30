// A reference picture of the search page for every combination of the modules that add a
// section to it (issue #355, ADR-024): the query "wusel" matches a chore and a reward, a
// recipe and a shopping item, 390 px wide. Update with:
//   flutter test --update-goldens test/golden/module_golden_search_test.dart
import '../support/module_golden.dart';
import '../support/module_matrix.dart';

void main() {
  moduleGoldenSuite(searchScreen);
}
