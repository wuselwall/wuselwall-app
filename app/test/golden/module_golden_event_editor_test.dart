// A reference picture of the event editor for every combination of the modules that add
// to it (issue #355, ADR-024): a new event (the rituals' fields: countdown, tradition)
// and the editor of an event that belongs to a trip (the trips' way to the trip), 390 px
// wide. Update with:
//   flutter test --update-goldens test/golden/module_golden_event_editor_test.dart
import 'package:flutter/material.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/features/calendar/ui/event_edit_args.dart';

import '../support/module_golden.dart';
import '../support/module_matrix.dart';
import '../support/module_world.dart';

void main() {
  moduleGoldenSuite(
    eventEditorScreen,
    pump: (t, switches, locale, dark) async {
      final container = await pumpWorld(
        t,
        switches: switches,
        locale: locale,
        dark: dark,
        size: const Size(390, 1500),
      );
      await goTo(t, container, Routes.eventEdit);
      return container;
    },
  );
  moduleGoldenSuite(
    eventEditorTripScreen,
    pump: (t, switches, locale, dark) async {
      final container = await pumpWorld(
        t,
        switches: switches,
        locale: locale,
        dark: dark,
        size: const Size(390, 844),
      );
      await goTo(
        t,
        container,
        Routes.eventEdit,
        extra: EventEditArgs(
          eventId: 'e-sardinien',
          occurrence: calendarOccurrences().last,
        ),
      );
      return container;
    },
  );
}
