import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/core/error/failure.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/photos/application/photo_providers.dart';
import 'package:wuselwall/features/photos/data/photos_repository.dart';
import 'package:wuselwall/features/photos/domain/photo_models.dart';
import 'package:wuselwall/features/settings/application/household_settings_providers.dart';
import 'package:wuselwall/features/settings/domain/household_setting.dart';
import 'package:wuselwall/features/trips/application/trip_providers.dart';
import 'package:wuselwall/features/trips/domain/trip_models.dart';

import '../support/fake_photos.dart';
import '../support/fake_trips.dart';
import '../support/fakes.dart';

// The photos behind the family's switch and their own settings (ADR-024, specs/32):
// today's sets are the memories and what the trips contribute, and nothing of the module
// asks the server while it is off or no source is connected. Test data only.

final _now = DateTime(2026, 12, 13, 9);

SettingEntry _setting(String key, Object? value, {SettingType? type}) =>
    SettingEntry(
      key: key,
      scope: SettingScope.household,
      type: type ?? (value is bool ? SettingType.boolean : SettingType.integer),
      constraints: const {},
      selfService: false,
      defaultValue: value,
      value: value,
      isDefault: true,
    );

/// The catalogue rows of a server with the photos; [module] null is an older server.
List<SettingEntry> _settings({
  bool? module = true,
  bool trips = true,
  bool screensaver = true,
  int minutes = 5,
  bool memories = true,
  int tripWeeks = 4,
}) => [
  _setting('module.trips', trips),
  if (module != null) ...[
    _setting('module.photos', module),
    _setting('photos.screensaver', screensaver),
    _setting('photos.screensaver_minutes', minutes),
    _setting('photos.memories', memories),
    _setting('photos.trip_weeks', tripWeeks),
  ],
];

final _memories = [
  PhotoSet(id: 'years-1', yearsAgo: 1, photos: [photo('m1'), photo('m2')]),
  PhotoSet(id: 'years-4', yearsAgo: 4, photos: [photo('m3')]),
];

final _ticino = Trip(
  id: 'ticino',
  title: 'Tessin',
  stage: TripStage.fixed,
  startsOn: DateTime(2026, 11, 27),
  endsOn: DateTime(2026, 12, 3),
);

FakePhotosRepository _photos({
  List<PhotoSource> sources = const [immichConnected],
}) => FakePhotosRepository(
  sources: sources,
  memorySets: _memories,
  rangePhotos: [photo('t1'), photo('t2')],
);

Future<ProviderContainer> _container(
  FakePhotosRepository photos,
  List<SettingEntry> settings, {
  List<Trip>? trips,
}) async {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      ...baseOverrides(
        identity: FakeIdentityRepository(current: device()),
        trips: FakeTripsRepository(trips: trips ?? [_ticino]),
        now: _now,
      ),
      photosRepositoryProvider.overrideWithValue(photos),
      householdSettingsProvider.overrideWith((ref) async => settings),
    ],
  );
  addTearDown(container.dispose);
  await container.read(sessionStateProvider.future);
  await container.read(householdSettingsProvider.future);
  // The trips are there, as on a wall that has been on for a while.
  await container.read(tripsProvider.future);
  // Kept alive as a screen would.
  container
    ..listen(todayPhotoSetsProvider, (_, _) {})
    ..listen(photoIdleMinutesProvider, (_, _) {});
  return container;
}

void main() {
  test(
    'the module is on only with its switch in the catalogue and on',
    () async {
      final on = await _container(_photos(), _settings());
      expect(on.read(photosOnProvider), isTrue);
      expect(on.read(moduleOnProvider('photos')), isTrue);

      final off = await _container(_photos(), _settings(module: false));
      expect(off.read(photosOnProvider), isFalse);

      // A server older than the photos has no switch: off, not "on without a switch".
      final older = await _container(_photos(), _settings(module: null));
      expect(older.read(photosOnProvider), isFalse);
      expect(older.read(moduleOnProvider('photos')), isFalse);
    },
  );

  test('today\'s sets are the memories, then a trip that just ended', () async {
    final photos = _photos();
    final c = await _container(photos, _settings());
    final sets = await c.read(todayPhotoSetsProvider.future);
    expect(sets.map((s) => (s.id, s.title, s.yearsAgo, s.photos.length)), [
      ('years-1', null, 1, 2),
      ('years-4', null, 4, 1),
      ('trip-ticino', 'Tessin', null, 2),
    ]);
    // The library is asked for the dates only, never for the trip's title.
    expect(photos.calls, contains('memories:2026-12-13'));
    expect(photos.calls, contains('range:2026-11-27..2026-12-03:60'));
    expect(photos.calls.join(), isNot(contains('Tessin')));
  });

  test(
    'with memories off only the trip is left, and nobody asks for them',
    () async {
      final photos = _photos();
      final c = await _container(photos, _settings(memories: false));
      final sets = await c.read(todayPhotoSetsProvider.future);
      expect(sets.map((s) => s.id), ['trip-ticino']);
      expect(photos.calls.where((c) => c.startsWith('memories')), isEmpty);
    },
  );

  test('with zero weeks no trip is among today\'s sets', () async {
    final photos = _photos();
    final c = await _container(photos, _settings(tripWeeks: 0));
    final sets = await c.read(todayPhotoSetsProvider.future);
    expect(sets.map((s) => s.id), ['years-1', 'years-4']);
    expect(photos.calls.where((c) => c.startsWith('range')), isEmpty);
  });

  test(
    'a trip over for longer than the weeks, or switched-off trips, add nothing',
    () async {
      final late = await _container(_photos(), _settings(tripWeeks: 1));
      expect(
        (await late.read(todayPhotoSetsProvider.future)).map((s) => s.id),
        ['years-1', 'years-4'],
      );
      final noTrips = await _container(_photos(), _settings(trips: false));
      expect(
        (await noTrips.read(todayPhotoSetsProvider.future)).map((s) => s.id),
        ['years-1', 'years-4'],
      );
    },
  );

  test('a part that fails leaves the others', () async {
    final photos = _photos()..failingActions.add('memories');
    final c = await _container(photos, _settings());
    expect((await c.read(todayPhotoSetsProvider.future)).map((s) => s.id), [
      'trip-ticino',
    ]);
  });

  test('with the module off nothing asks the server', () async {
    // Every call of this repository fails: an answer proves nobody asked.
    final photos = _photos()..failure = const NetworkFailure();
    final c = await _container(photos, _settings(module: false));
    expect(await c.read(photoSourcesProvider.future), isEmpty);
    expect(await c.read(photoCatalogueProvider.future), isEmpty);
    expect(await c.read(photoMemoriesProvider.future), isEmpty);
    expect(await c.read(todayPhotoSetsProvider.future), isEmpty);
    expect(c.read(photoIdleMinutesProvider), isNull);
    await expectLater(
      c.read(photoBytesProvider(PhotoRef(photo('m1'), PhotoSize.thumb)).future),
      throwsA(isA<PhotosOff>()),
    );
    expect(photos.calls, isEmpty);
  });

  test('without a connected source only the sources are read', () async {
    for (final sources in [
      const <PhotoSource>[],
      const [PhotoSource(provider: 'immich', hasKey: true)],
      const [PhotoSource(provider: 'immich', enabled: true)],
    ]) {
      final photos = _photos(sources: sources);
      final c = await _container(photos, _settings());
      await c.read(photoSourcesProvider.future);
      expect(c.read(photosConnectedProvider), isFalse);
      expect(await c.read(todayPhotoSetsProvider.future), isEmpty);
      expect(c.read(photoIdleMinutesProvider), isNull);
      expect(photos.calls.toSet(), {'sources'});
    }
  });

  test('the slideshow\'s minutes follow the settings', () async {
    final five = await _container(_photos(), _settings());
    await five.read(photoSourcesProvider.future);
    expect(five.read(photoIdleMinutesProvider), 5);

    final twenty = await _container(_photos(), _settings(minutes: 20));
    await twenty.read(photoSourcesProvider.future);
    expect(twenty.read(photoIdleMinutesProvider), 20);

    final off = await _container(_photos(), _settings(screensaver: false));
    await off.read(photoSourcesProvider.future);
    expect(off.read(photoIdleMinutesProvider), isNull);
  });

  test('a picture is fetched once and then comes from memory', () async {
    final photos = _photos();
    final c = await _container(photos, _settings());
    await c.read(photoSourcesProvider.future);
    final picture = PhotoRef(photo('m1'), PhotoSize.thumb);
    expect(await c.read(photoBytesProvider(picture).future), onePixelPng);
    c.invalidate(photoBytesProvider(picture));
    expect(await c.read(photoBytesProvider(picture).future), onePixelPng);
    // The other size is another picture.
    await c.read(
      photoBytesProvider(PhotoRef(photo('m1'), PhotoSize.preview)).future,
    );
    expect(photos.calls.where((c) => c.startsWith('image')), [
      'image:m1:thumb',
      'image:m1:preview',
    ]);
    expect(c.read(photoStoreProvider).length, 2);
  });
}
