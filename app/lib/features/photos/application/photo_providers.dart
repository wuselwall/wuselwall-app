import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/core/realtime/household_channel.dart';
import 'package:wuselwall/core/server/server_providers.dart';
import 'package:wuselwall/core/time/clock.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/photos/application/photo_store.dart';
import 'package:wuselwall/features/photos/application/photos_slots.dart';
import 'package:wuselwall/features/photos/data/photos_repository.dart';
import 'package:wuselwall/features/photos/domain/photo_models.dart';
import 'package:wuselwall/features/settings/application/household_settings_providers.dart';

/// Every call for a list or a picture counts against the library's day (ADR-025 "A
/// polite ceiling"): one that failed is not asked again by itself.
Duration? _never(int retryCount, Object error) => null;

/// The longest range the server answers in one call (specs/32, action `range`).
const photoRangeMaxDays = 60;

/// Whether the family has its photos switched on: the server has them (specs/32) and
/// the switch `module.photos` (off by default) is in the catalogue and on. While the
/// family's settings load, the switches are not known and every module counts as on;
/// the photos, which start off, wait instead, so nothing shows and goes.
final photosOnProvider = Provider<bool>(
  (ref) =>
      ref.watch(serverSupportsProvider(featurePhotos)) &&
      ref.watch(
        householdSettingsProvider.select(
          (s) =>
              s.value?.any((e) => e.key == 'module.$photosModuleId') ?? false,
        ),
      ) &&
      ref.watch(moduleOnProvider(photosModuleId)),
);

/// Whether the person acting is a guardian: who connects, changes and tests a source.
/// The server enforces it; this hides what would be refused.
final photoGuardianProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(actingMemberProvider)?.isGuardian ?? false,
);

/// The four settings of the module, with the catalogue's defaults while they load.
final photoSettingsProvider = Provider<PhotoSettings>((ref) {
  final entries = ref.watch(householdSettingsProvider).value ?? const [];
  Object? value(String key) => resolveSetting(entries, key)?.value;
  const standard = PhotoSettings();
  return PhotoSettings(
    screensaver: value('photos.screensaver') != false,
    screensaverMinutes: switch (value('photos.screensaver_minutes')) {
      final num n => n.toInt().clamp(2, 60),
      _ => standard.screensaverMinutes,
    },
    memories: value('photos.memories') != false,
    tripWeeks: switch (value('photos.trip_weeks')) {
      final num n => n.toInt().clamp(0, 12),
      _ => standard.tripWeeks,
    },
  );
});

/// The kinds of library the server knows; empty while the module is off.
final photoCatalogueProvider =
    FutureProvider.autoDispose<List<PhotoProviderInfo>>((ref) async {
      ref.watch(deviceKeyProvider);
      if (!ref.watch(photosOnProvider)) return const [];
      return (await ref.watch(photosRepositoryProvider).catalogue()).unwrap();
    });

/// What the household connected (`api.photo_sources`); empty while the module is off,
/// without asking the server. Read again when the settings change (topic `settings`,
/// which every change of a source broadcasts).
final photoSourcesProvider = FutureProvider.autoDispose<List<PhotoSource>>((
  ref,
) async {
  ref.watch(deviceKeyProvider);
  if (!ref.watch(photosOnProvider)) return const [];
  final householdId = ref.watch(deviceProvider).value?.householdId;
  if (householdId != null) {
    refreshOnInvalidation(ref, householdId: householdId, topic: 'settings');
  }
  return (await ref.watch(photosRepositoryProvider).sources()).unwrap();
});

/// The source that answers: the first one switched on with a key. Null while the module
/// is off, while loading, and when nothing is connected.
final photoSourceProvider = Provider.autoDispose<PhotoSource?>(
  (ref) => ref
      .watch(photoSourcesProvider)
      .value
      ?.where((s) => s.connected)
      .firstOrNull,
);

/// Whether pictures can be asked for at all: the module is on and a source is connected.
/// Every provider below is idle without it.
final photosConnectedProvider = Provider.autoDispose<bool>(
  (ref) =>
      ref.watch(photosOnProvider) && ref.watch(photoSourceProvider) != null,
);

/// The same, for a provider that loads: it waits for the sources instead of taking
/// "still loading" for "not connected".
Future<bool> _connected(Ref ref) async {
  if (!ref.watch(photosOnProvider)) return false;
  try {
    final sources = await ref.watch(photoSourcesProvider.future);
    return sources.any((s) => s.connected);
  } on Object {
    return false;
  }
}

/// The addresses of the sources, for a guardian's settings page; empty for anyone else.
final photoAddressesProvider = FutureProvider.autoDispose<Map<String, String>>((
  ref,
) async {
  if (!ref.watch(photosOnProvider) || !ref.watch(photoGuardianProvider)) {
    return const {};
  }
  // A changed source has a changed address.
  ref.watch(photoSourcesProvider);
  final result = await ref
      .watch(photosRepositoryProvider)
      .addresses(actor: ref.watch(actingProfileProvider));
  return result.valueOrNull ?? const {};
});

/// The pictures of today's date in earlier years; none while memories are off or nothing
/// is connected.
final photoMemoriesProvider = FutureProvider.autoDispose<List<PhotoSet>>((
  ref,
) async {
  if (!ref.watch(photoSettingsProvider.select((s) => s.memories)) ||
      !await _connected(ref)) {
    return const [];
  }
  final today = ref.watch(todayProvider);
  final actor = ref.watch(actingProfileProvider);
  return (await ref
          .watch(photosRepositoryProvider)
          .memories(date: today, actor: actor))
      .unwrap();
}, retry: _never);

/// A range of days and how many pictures of it are wanted.
typedef PhotoRange = ({DateTime from, DateTime to, int limit});

/// [from]..[to] as the server takes it: whole days, not into the future and at most
/// [photoRangeMaxDays] long (the first days are kept). Null when nothing is left.
PhotoRange? photoRangeUntil(
  DateTime from,
  DateTime to,
  DateTime today, {
  int limit = 60,
}) {
  final start = DateTime(from.year, from.month, from.day);
  var end = DateTime(to.year, to.month, to.day);
  final now = DateTime(today.year, today.month, today.day);
  if (end.isAfter(now)) end = now;
  final last = DateTime(
    start.year,
    start.month,
    start.day + photoRangeMaxDays - 1,
  );
  if (end.isAfter(last)) end = last;
  if (end.isBefore(start)) return null;
  return (from: start, to: end, limit: limit);
}

/// The pictures taken in a range of days, oldest first; none while nothing is connected.
final photoRangeProvider = FutureProvider.autoDispose
    .family<List<Photo>, PhotoRange>((ref, range) async {
      if (!await _connected(ref)) return const [];
      final actor = ref.watch(actingProfileProvider);
      return (await ref
              .watch(photosRepositoryProvider)
              .range(
                from: range.from,
                to: range.to,
                limit: range.limit,
                actor: actor,
              ))
          .unwrap();
    }, retry: _never);

/// What the other modules ask for today ([photoSetsSlot]); none while
/// `photos.trip_weeks` is 0 or nothing is connected.
final photoSetRequestsProvider =
    FutureProvider.autoDispose<List<PhotoSetRequest>>((ref) async {
      if (!await _connected(ref)) return const [];
      final weeks = ref.watch(photoSettingsProvider.select((s) => s.tripWeeks));
      if (weeks <= 0) return const [];
      final today = ref.watch(todayProvider);
      // Each part is started before any is awaited, and one that fails gives nothing.
      final parts = [
        for (final part in ref.slot(photoSetsSlot))
          part(
            ref,
            today,
            weeks,
          ).catchError((Object _) => const <PhotoSetRequest>[]),
      ];
      return [for (final part in parts) ...await part];
    }, retry: _never);

/// Today's sets (specs/32): the memories, newest year first, then what the other
/// modules contribute (a trip that just ended). A set without a picture is left out. A
/// part that fails gives no set: the card and the slideshow show what there is.
final todayPhotoSetsProvider = FutureProvider.autoDispose<List<PhotoSet>>((
  ref,
) async {
  if (!await _connected(ref)) return const [];
  final today = ref.watch(todayProvider);
  final requestsLoading = ref.watch(photoSetRequestsProvider.future);
  // Each part is quiet from the start: one that fails while another is awaited must
  // not be an error nobody listens to.
  Future<List<T>> quiet<T>(Future<List<T>> part) async {
    try {
      return await part;
    } on Object {
      return const [];
    }
  }

  final memories = quiet(ref.watch(photoMemoriesProvider.future));
  final requests = await quiet(requestsLoading);
  final ranges = [
    for (final request in requests)
      (
        request,
        switch (photoRangeUntil(request.from, request.to, today)) {
          null => Future.value(const <Photo>[]),
          final range => quiet(ref.watch(photoRangeProvider(range).future)),
        },
      ),
  ];
  return [
    ...await memories,
    for (final (request, photos) in ranges)
      if (await photos case final found when found.isNotEmpty)
        PhotoSet(id: request.id, title: request.title, photos: found),
  ];
});

/// The pictures held on this device: memory only, at most 40. A new, empty store when
/// the device or the connection changes, so that a disconnected source ends every
/// picture at once.
final photoStoreProvider = Provider<PhotoStore>((ref) {
  ref.watch(deviceKeyProvider);
  ref.watch(photosConnectedProvider);
  return PhotoStore();
});

/// One picture in one size.
@immutable
class PhotoRef {
  const PhotoRef(this.photo, this.size);

  final Photo photo;
  final PhotoSize size;

  String get key => '${photo.provider}/${photo.id}/${size.wire}';

  @override
  bool operator ==(Object other) => other is PhotoRef && other.key == key;

  @override
  int get hashCode => key.hashCode;
}

/// Loads one picture: from the device's memory, or through the family's server into it.
/// Fails with [PhotosOff] while nothing is connected.
typedef PhotoLoader = Future<Uint8List> Function(PhotoRef picture);

final photoLoaderProvider = Provider.autoDispose<PhotoLoader>((ref) {
  final store = ref.watch(photoStoreProvider);
  final connected = ref.watch(photosConnectedProvider);
  final repository = ref.watch(photosRepositoryProvider);
  final actor = ref.watch(actingProfileProvider);
  return (picture) {
    if (!connected) return Future.error(const PhotosOff(), StackTrace.empty);
    return store.fetch(
      picture.key,
      () async => (await repository.image(
        photo: picture.photo,
        size: picture.size,
        actor: actor,
      )).unwrap().bytes,
    );
  };
});

/// The bytes of one picture. Fails while nothing is connected, so a picture on screen
/// goes when its source does.
final photoBytesProvider = FutureProvider.autoDispose
    .family<Uint8List, PhotoRef>(
      (ref, picture) => ref.watch(photoLoaderProvider)(picture),
      retry: _never,
    );

/// No source is connected: there is no picture to show.
class PhotosOff implements Exception {
  const PhotosOff();
}

/// After how many minutes without a touch the slideshow covers the family display; null
/// for never (the module is off, `photos.screensaver` is off, or nothing is connected).
final photoIdleMinutesProvider = Provider.autoDispose<int?>((ref) {
  if (!ref.watch(photosConnectedProvider)) return null;
  final settings = ref.watch(photoSettingsProvider);
  return settings.screensaver ? settings.screensaverMinutes : null;
});
