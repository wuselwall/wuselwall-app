import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/modules/family_module.dart';

/// A set of pictures another module asks for (specs/32 "Trip pictures"): the pictures
/// taken from [from] to [to], shown under [title]. The library is asked only for the
/// dates, never for the title (ADR-025).
@immutable
class PhotoSetRequest {
  const PhotoSetRequest({
    required this.id,
    required this.title,
    required this.from,
    required this.to,
  });

  /// Stable across rebuilds, such as `trip-<id>`.
  final String id;
  final String title;

  /// Local dates, both included.
  final DateTime from;
  final DateTime to;

  @override
  bool operator ==(Object other) =>
      other is PhotoSetRequest &&
      other.id == id &&
      other.title == title &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(id, title, from, to);
}

/// What a module adds to today's sets. Called inside the photos' own provider with its
/// [ref], so what the part watches reloads the sets; it answers once it knows (a list
/// that is still loading is awaited, so the slideshow never starts without it).
/// [today] is the device's date and [weeks] the family's `photos.trip_weeks` (1–12):
/// how long after its end something stays among today's sets. Not called while that
/// setting is 0.
typedef PhotoSetsPart = Future<List<PhotoSetRequest>> Function(
  Ref ref,
  DateTime today,
  int weeks,
);

/// The sets other modules add to the pictures of the day (ADR-024): a trip that just
/// ended. The photos module names none of them.
const photoSetsSlot = ModuleSlot<PhotoSetsPart>('photos.sets');
