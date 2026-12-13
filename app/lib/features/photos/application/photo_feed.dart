import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/photos/application/photo_providers.dart';
import 'package:wuselwall/features/photos/data/photos_repository.dart';
import 'package:wuselwall/features/photos/domain/photo_models.dart';

/// One picture of the slideshow; [set] is the set it belongs to, null for a random one.
@immutable
class PhotoSlide {
  const PhotoSlide(this.photo, [this.set]);

  final Photo photo;
  final PhotoSet? set;
}

/// How many random pictures the slideshow asks for at a time (specs/32).
const photoFeedBatch = 30;

/// The order of the wall's slideshow (specs/32 "The wall's slideshow"): today's sets
/// first, each picture once, then random pictures of the source, a batch at a time,
/// without end.
class PhotoFeed {
  PhotoFeed({required this.sets, required this.random});

  /// Today's sets, asked once.
  final Future<List<PhotoSet>> Function() sets;

  /// The next batch of random pictures.
  final Future<Result<List<Photo>>> Function() random;

  final _queue = Queue<PhotoSlide>();
  var _setsTaken = false;

  /// The next picture; null when the source gave none (it failed, or is empty): the
  /// slideshow ends then.
  Future<PhotoSlide?> next() async {
    if (!_setsTaken) {
      _setsTaken = true;
      final seen = <String>{};
      for (final set in await sets()) {
        for (final photo in set.photos) {
          if (seen.add(photo.key)) _queue.add(PhotoSlide(photo, set));
        }
      }
    }
    if (_queue.isEmpty) {
      final batch = (await random()).valueOrNull ?? const <Photo>[];
      _queue.addAll(batch.map(PhotoSlide.new));
    }
    return _queue.isEmpty ? null : _queue.removeFirst();
  }
}

/// A new feed for one run of the slideshow, for the widget that shows it: [ref] is read
/// each time the feed asks, so it must live as long as the feed is used.
PhotoFeed photoFeedOf(WidgetRef ref) => PhotoFeed(
  sets: () async {
    try {
      return await ref.read(todayPhotoSetsProvider.future);
    } on Object {
      return const [];
    }
  },
  random: () => ref
      .read(photosRepositoryProvider)
      .random(count: photoFeedBatch, actor: ref.read(actingProfileProvider)),
);

/// How long the slideshow shows one picture (specs/32: 20 seconds).
final photoSlideIntervalProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 20),
);
