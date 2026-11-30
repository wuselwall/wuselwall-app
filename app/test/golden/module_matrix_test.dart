// The set of modules of each screen is derived from the slots it reads, and the pictures
// of every combination (module_golden_*_test.dart) must have been made for exactly that
// set (issue #355). A new module that contributes to a screen, a new slot, or a slot
// that moves, fails here with the file to run, instead of leaving a screen without a
// picture for the new combination.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';

import '../support/module_matrix.dart';
import '../support/module_screens.dart';

/// The test file that makes a screen's pictures.
const _suiteOf = {
  'wall': 'module_golden_wall_test.dart',
  'wall_child': 'module_golden_wall_test.dart',
  'today': 'module_golden_today_test.dart',
  'kid_today': 'module_golden_kid_today_test.dart',
  'kid_simple': 'module_golden_kid_simple_test.dart',
  'nav_bar': 'module_golden_nav_test.dart',
  'nav_rail': 'module_golden_nav_test.dart',
  'settings': 'module_golden_settings_test.dart',
  'search': 'module_golden_search_test.dart',
  'new_event': 'module_golden_new_event_test.dart',
  'event_editor': 'module_golden_event_editor_test.dart',
  'event_editor_trip': 'module_golden_event_editor_test.dart',
};

Set<String> _modulesOf(ModuleScreen screen) => screen == settingsScreen
    ? derivedSettingsModules()
    : derivedModules(screen);

/// The names of the pictures in a screen's folder, without `.png`.
Set<String> _picturesOf(ModuleScreen screen) {
  final dir = Directory('test/golden/goldens/modules/${screen.id}');
  if (!dir.existsSync()) return {};
  return {
    for (final file in dir.listSync().whereType<File>())
      if (file.path.endsWith('.png'))
        file.uri.pathSegments.last.replaceFirst(RegExp(r'\.png$'), ''),
  };
}

/// Every picture a screen's suite makes, by name.
Set<String> _expectedPictures(ModuleScreen screen, Set<String> shown) => {
  for (final on in subsetsOf(shown)) '${screen.id}__${subsetName(on)}',
  for (final on in [shown, <String>{}]) ...[
    '${screen.id}__${subsetName(on)}__dark',
    '${screen.id}__${subsetName(on)}__en',
  ],
};

void main() {
  final declared = declaredSlotNames();

  test('the slots are found in the source', () {
    expect(declared, contains('home.section'));
    expect(declared.length, greaterThan(40));
  });

  test('every slot a module fills is declared by a shell', () {
    final filled = {
      for (final module in familyModules)
        for (final c in module.contributions) c.slot.name,
    };
    expect(filled.difference(declared), isEmpty);
  });

  test('every slot is drawn by a screen with pictures or has a reason not to be', () {
    final drawn = {for (final screen in moduleScreens) ...screen.slots};
    final undecided = declared
        .difference(drawn)
        .difference(slotsWithoutPicture.keys.toSet());
    expect(
      undecided,
      isEmpty,
      reason:
          'A shell declares slots that no screen in module_matrix.dart draws: '
          '$undecided. Add them to the screen that shows them (and make its '
          'pictures), or to slotsWithoutPicture with the reason.',
    );
    expect(
      drawn.difference(declared),
      isEmpty,
      reason: 'A screen names a slot that no shell declares.',
    );
    expect(
      slotsWithoutPicture.keys.toSet().difference(declared),
      isEmpty,
      reason: 'slotsWithoutPicture names a slot that no shell declares.',
    );
    expect(
      slotsWithoutPicture.keys.toSet().intersection(drawn),
      isEmpty,
      reason: 'a slot is both drawn and listed as not drawn',
    );
  });

  for (final screen in moduleScreens) {
    group('${screen.id}: its pictures match its modules', () {
      final shown = _modulesOf(screen);

      test('the screen has modules, and few enough for a picture each', () {
        expect(shown, isNotEmpty, reason: '${screen.id} shows no module');
        expect(
          1 << shown.length,
          lessThanOrEqualTo(64),
          reason:
              '${screen.id} shows ${shown.length} modules ($shown): '
              '${1 << shown.length} pictures are too many; decide what to do.',
        );
      });

      test('the pictures were made for the modules the screen shows now', () {
        final pictures = _picturesOf(screen);
        final made = <String>{};
        for (final name in pictures) {
          final ids = name.split('__')[1];
          if (ids != 'none') made.addAll(ids.split('+'));
        }
        expect(
          made,
          shown,
          reason:
              '${screen.id}: the pictures in goldens/modules/${screen.id} were '
              'made for the modules $made, but the screen now shows $shown. '
              'Run `flutter test --update-goldens test/golden/${_suiteOf[screen.id]}` '
              'and look at the new pictures.',
        );
      });

      test('there is a picture for every combination, and none left over', () {
        final expected = _expectedPictures(screen, shown);
        final pictures = _picturesOf(screen);
        expect(
          expected.difference(pictures),
          isEmpty,
          reason: 'pictures missing for ${screen.id}',
        );
        expect(
          pictures.difference(expected),
          isEmpty,
          reason: 'pictures of ${screen.id} that no combination makes any more',
        );
      });
    });
  }
}
