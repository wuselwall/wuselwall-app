// A module that is not in a screen's set must not change that screen by a single pixel
// (issue #355). For every screen and every module outside its set, the screen is built
// with that module on and with it off (every other module on) and the two pictures must
// be identical. A difference means the set is wrong: the module shows on the screen
// through something the slots do not tell, and belongs in the screen's `data` in
// module_matrix.dart, with its own pictures.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

import '../support/module_golden.dart';
import '../support/module_matrix.dart';
import '../support/module_screens.dart';

void main() {
  setUpAll(prepareGoldens);
  tearDownAll(restoreGoldens);

  for (final screen in moduleScreens) {
    final setup = screenSetups[screen.id]!;
    final inside = shownModules(screen);
    for (final module in allModuleIds.where((m) => !inside.contains(m))) {
      testWidgets(
        '${screen.id}: $module is not in the set and changes nothing',
        (t) async {
          Future<List<int>> picture({required bool on}) async {
            final container = await setup.pump(
              t,
              allSwitches({
                for (final m in allModuleIds)
                  if (on || m != module) m,
              }),
              const Locale('de'),
              false,
            );
            expect(t.takeException(), isNull);
            await settleImages(t);
            final bytes = await captureRgba(t, setup.crop?.call(t));
            await unmountApp(t, container);
            return bytes;
          }

          final withModule = await picture(on: true);
          final without = await picture(on: false);
          var different = 0;
          for (var i = 0; i < withModule.length; i += 4) {
            if (withModule[i] != without[i] ||
                withModule[i + 1] != without[i + 1] ||
                withModule[i + 2] != without[i + 2]) {
              different++;
            }
          }
          expect(
            different,
            0,
            reason:
                '${screen.id}: switching $module on and off changes $different '
                'pixels, so $module shows on this screen (it is outside the set '
                '$inside). Name what shows in the screen\'s `data` in '
                'module_matrix.dart and make its pictures.',
          );
        },
      );
    }
  }
}
