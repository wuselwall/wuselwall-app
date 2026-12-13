import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/board/application/board_slots.dart';
import 'package:wuselwall/features/photos/application/photo_providers.dart';
import 'package:wuselwall/features/photos/ui/photo_slideshow.dart';

/// What the photos add to the wall (ADR-024, specs/32 "The wall's slideshow"): the
/// slideshow that covers the idle family display, after the family's minutes, while
/// `photos.screensaver` is on and a source is connected.
final List<Contribution<Object?>> photosBoardContributions = [
  boardIdleSlot.add((minutes: _minutes, build: _slideshow)),
];

// Typed functions, not closures: a closure that reads a provider here would make the
// list of modules infer its own type through itself.

int? _minutes(WidgetRef ref) => ref.watch(photoIdleMinutesProvider);

Widget _slideshow(BuildContext context, VoidCallback onEnd) =>
    PhotoSlideshow(onEnd: onEnd);
