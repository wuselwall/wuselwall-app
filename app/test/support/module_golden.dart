// The frame of a suite of pictures: one golden for every combination of the modules that
// show on a screen (issue #355), named so that a person finds the one they look for:
// `goldens/modules/<screen>/<screen>__<modules that are on, sorted, joined by +, or none>.png`.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/app.dart';
import 'package:wuselwall/core/ui/motion.dart';

import 'fakes.dart';
import 'module_matrix.dart';
import 'module_screens.dart';
import 'module_world.dart';

/// How a picture is made: the family's switches, the language and the theme.
typedef ModuleScreenPump = Future<ProviderContainer> Function(
  WidgetTester t,
  Map<String, bool> switches,
  Locale locale,
  bool dark,
);

/// A golden folder relative to the test files in `test/golden/`.
String goldenFile(ModuleScreen screen, Set<String> on, {String variant = ''}) =>
    'goldens/modules/${screen.id}/${screen.id}__${subsetName(on)}$variant.png';

/// Compares a picture with its golden by looking at what a person sees: a pixel counts
/// as different only when one of its channels moves by more than [channelSlack] of 255,
/// and the picture fails when more than [pixelShare] of its pixels differ. That absorbs
/// the last-bit differences that anti-aliasing can show between two machines, and still
/// fails for a tile, a label or an icon that appears or disappears. Updating writes the
/// file as the default comparator does.
class _SlackComparator extends LocalFileComparator {
  _SlackComparator(super.testFile);

  static const channelSlack = 24;
  static const pixelShare = 0.00005;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final expected = await getGoldenBytes(golden);
    final a = await _rgba(imageBytes);
    final b = await _rgba(Uint8List.fromList(expected));
    if (a.width != b.width || a.height != b.height) {
      throw FlutterError(
        'Golden ${golden.path}: the picture is ${a.width}x${a.height}, '
        'the golden ${b.width}x${b.height}.',
      );
    }
    var different = 0;
    for (var i = 0; i < a.bytes.length; i += 4) {
      for (var c = 0; c < 4; c++) {
        if ((a.bytes[i + c] - b.bytes[i + c]).abs() > channelSlack) {
          different++;
          break;
        }
      }
    }
    final pixels = a.width * a.height;
    if (different > pixels * pixelShare) {
      throw FlutterError(
        'Golden ${golden.path}: $different of $pixels pixels differ '
        '(more than ${(pixelShare * 100).toStringAsFixed(4)} %). Run '
        '`flutter test --update-goldens <this file>` if the change is meant.',
      );
    }
    return true;
  }

  Future<({int width, int height, Uint8List bytes})> _rgba(
    Uint8List png,
  ) async {
    final codec = await ui.instantiateImageCodec(png);
    final image = (await codec.getNextFrame()).image;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final result = (
      width: image.width,
      height: image.height,
      bytes: data!.buffer.asUint8List(),
    );
    image.dispose();
    codec.dispose();
    return result;
  }
}

/// Decodes every picture on screen (the emoji pictures are assets that decode on a real
/// thread), then draws the frame again, so a golden never shows a picture half loaded.
Future<void> settleImages(WidgetTester t) async {
  for (var round = 0; round < 3; round++) {
    final images = find.byType(Image).evaluate().toList();
    if (images.isEmpty) return;
    await t.runAsync(() async {
      for (final element in images) {
        final image = element.widget as Image;
        await precacheImage(image.image, element);
      }
    });
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// Call from `tearDownAll`: the settings `prepareGoldens` changed.
void restoreGoldens() {
  StillMode.enabled = false;
  WidgetsApp.debugAllowBannerOverride = true;
}

/// Call from `setUpAll` of a golden file: the app's fonts and the comparator.
Future<void> prepareGoldens() async {
  // The pictures need the same words and poses every time: Wusel says the first variant
  // of a line (otherwise the greeting follows the real time of day) and never blinks.
  StillMode.enabled = true;
  // No red debug ribbon over the top-right corner of every picture.
  WidgetsApp.debugAllowBannerOverride = false;
  await loadGoldenFonts();
  final base = goldenFileComparator;
  if (base is LocalFileComparator) {
    goldenFileComparator = _SlackComparator(
      Uri.parse('${base.basedir}module_golden.dart'),
    );
  }
}

/// Checks the part of the screen inside [area] (in logical pixels, the app at 1:1)
/// against the golden [file]: for a picture about one part of a screen, such as the
/// navigation.
Future<void> expectCroppedGolden(WidgetTester t, Rect area, String file) async {
  final bytes = (await t.runAsync(() async {
    final whole = await captureImage(t.element(find.byType(WuselWallApp)));
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawImageRect(
      whole,
      area,
      Rect.fromLTWH(0, 0, area.width, area.height),
      Paint(),
    );
    final cropped = await recorder.endRecording().toImage(
      area.width.round(),
      area.height.round(),
    );
    final data = await cropped.toByteData(format: ui.ImageByteFormat.png);
    whole.dispose();
    cropped.dispose();
    return data!.buffer.asUint8List();
  }))!;
  final uri = Uri.parse(file);
  // File access needs the real clock, as in flutter_test's own golden matcher.
  await t.runAsync(() async {
    if (autoUpdateGoldenFiles) {
      await goldenFileComparator.update(uri, bytes);
    } else {
      await goldenFileComparator.compare(bytes, uri);
    }
  });
}

/// The pixels of the app as the screen shows them ([crop] when it is a part): to compare
/// two renderings exactly.
Future<Uint8List> captureRgba(WidgetTester t, Rect? crop) async {
  return (await t.runAsync(() async {
    final whole = await captureImage(t.element(find.byType(WuselWallApp)));
    final area =
        crop ??
        Rect.fromLTWH(0, 0, whole.width.toDouble(), whole.height.toDouble());
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawImageRect(
      whole,
      area,
      Rect.fromLTWH(0, 0, area.width, area.height),
      Paint(),
    );
    final cropped = await recorder.endRecording().toImage(
      area.width.round(),
      area.height.round(),
    );
    final data = await cropped.toByteData(format: ui.ImageByteFormat.rawRgba);
    whole.dispose();
    cropped.dispose();
    return data!.buffer.asUint8List();
  }))!;
}

/// The suite of one screen: a picture for every subset of its modules (German, light),
/// and for all on and none on additionally in the dark theme and in English; a module
/// marked default off is off in those and pictured against two backgrounds
/// ([modulePictures]).
void moduleGoldenSuite(ModuleScreen screen) {
  final shown = shownModules(screen);
  final setup = screenSetups[screen.id]!;
  final combined = combinedModules(shown);

  setUpAll(prepareGoldens);
  tearDownAll(restoreGoldens);

  Future<void> picture(WidgetTester t, ModulePicture p) async {
    final container = await setup.pump(
      t,
      switchesFor(shown, p.on),
      p.english ? const Locale('en') : const Locale('de'),
      p.dark,
    );
    expect(t.takeException(), isNull);
    await settleImages(t);
    final file = goldenFile(screen, p.on, variant: p.variant);
    if (setup.crop != null) {
      await expectCroppedGolden(t, setup.crop!(t), file);
    } else {
      await expectLater(find.byType(WuselWallApp), matchesGoldenFile(file));
    }
    await unmountApp(t, container);
  }

  final pictures = modulePictures(shown);
  final everyCombination = [
    for (final p in pictures)
      if (p.on.every(combined.contains)) p,
  ];

  group('${screen.id}: every combination of ${subsetName(combined)}', () {
    for (final p in everyCombination.where((p) => p.variant.isEmpty)) {
      testWidgets('on: ${subsetName(p.on)}', (t) => picture(t, p));
    }
  });

  group('${screen.id}: all on and none, dark and English', () {
    for (final p in everyCombination.where((p) => p.variant.isNotEmpty)) {
      testWidgets(
        '${p.dark ? 'dark' : 'English'}, on: ${subsetName(p.on)}',
        (t) => picture(t, p),
      );
    }
  });

  for (final module in shown.difference(combined)) {
    group('${screen.id}: $module against two backgrounds', () {
      for (final p in pictures.where((p) => p.on.contains(module))) {
        testWidgets(
          '${p.dark
              ? 'dark, '
              : p.english
              ? 'English, '
              : ''}on: ${subsetName(p.on)}',
          (t) => picture(t, p),
        );
      }
    });
  }
}
