// A reference picture of the event editor for every combination of the modules that add
// to it (issue #355, ADR-024): a new event (the rituals' fields: countdown, tradition)
// and the editor of an event that belongs to a trip (the trips' way to the trip), 390 px
// wide. Update with:
//   flutter test --update-goldens test/golden/module_golden_event_editor_test.dart
import '../support/module_golden.dart';
import '../support/module_matrix.dart';

void main() {
  moduleGoldenSuite(eventEditorScreen);
  moduleGoldenSuite(eventEditorTripScreen);
}
