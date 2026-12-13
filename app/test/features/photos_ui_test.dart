import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/app/theme/app_theme.dart';
import 'package:wuselwall/app/theme/palette.dart';
import 'package:wuselwall/app/theme/ui_register.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/photos/application/photo_feed.dart';
import 'package:wuselwall/features/photos/data/photos_repository.dart';
import 'package:wuselwall/features/photos/domain/photo_models.dart';
import 'package:wuselwall/features/photos/ui/photo_slideshow.dart';
import 'package:wuselwall/features/settings/application/household_settings_providers.dart';
import 'package:wuselwall/features/settings/application/settings_view.dart';
import 'package:wuselwall/features/settings/domain/household_setting.dart';
import 'package:wuselwall/features/trips/domain/trip_models.dart';

import '../support/fake_photos.dart';
import '../support/fake_trips.dart';
import '../support/fakes.dart';

// What a family sees of its photos (specs/32): the settings page for a guardian and for
// another adult, the memories card, the viewer, a trip's pictures and the slideshow.
// Test data only.

final _en = lookupAppLocalizations(const Locale('en'));
final _now = DateTime(2026, 12, 13, 9);

const _adult = Member(
  id: 'p-adult',
  displayName: 'Mama',
  color: Color(0xFF3366AA),
  role: Role.member,
  active: true,
);

SettingEntry _setting(
  String key,
  Object? value, {
  Map<String, dynamic> constraints = const {},
}) => SettingEntry(
  key: key,
  scope: SettingScope.household,
  type: value is bool ? SettingType.boolean : SettingType.integer,
  constraints: constraints,
  selfService: false,
  defaultValue: value,
  value: value,
  isDefault: true,
);

List<SettingEntry> _settings({bool module = true}) => [
  _setting('module.trips', true),
  _setting('module.photos', module),
  _setting('photos.screensaver', true),
  _setting(
    'photos.screensaver_minutes',
    5,
    constraints: const {'min': 2, 'max': 60},
  ),
  _setting('photos.memories', true),
  _setting('photos.trip_weeks', 4, constraints: const {'min': 0, 'max': 12}),
];

final _lastYear = DateTime(2025, 12, 13, 10);

FakePhotosRepository _photos({
  List<PhotoSource> sources = const [immichConnected],
}) => FakePhotosRepository(
  sources: sources,
  memorySets: [
    PhotoSet(
      id: 'years-1',
      yearsAgo: 1,
      photos: [photo('m1', _lastYear), photo('m2', _lastYear)],
    ),
    PhotoSet(
      id: 'years-3',
      yearsAgo: 3,
      photos: [photo('m3', DateTime(2023, 12, 13, 10))],
    ),
  ],
  rangePhotos: [
    photo('t1', DateTime(2026, 11, 28, 9)),
    photo('t2', DateTime(2026, 11, 29, 9)),
  ],
  randomPhotos: [photo('r1'), photo('r2')],
  albumList: const [PhotoAlbum(id: 'al-1', name: 'Familie', count: 12)],
);

final _ticino = Trip(
  id: 'ticino',
  title: 'Tessin',
  stage: TripStage.fixed,
  startsOn: DateTime(2026, 11, 27),
  endsOn: DateTime(2026, 12, 3),
);

List<Override> _overrides(
  FakePhotosRepository photos, {
  bool module = true,
  bool guardian = true,
  SettingsView view = SettingsView.basic,
}) => [
  ...baseOverrides(
    identity: FakeIdentityRepository(
      current: device(profileId: guardian ? guardianId : _adult.id),
      members: [...testMembers, _adult],
    ),
    trips: FakeTripsRepository(trips: [_ticino]),
    settingsView: view,
    now: _now,
  ),
  photosRepositoryProvider.overrideWithValue(photos),
  householdSettingsProvider.overrideWith(
    (ref) async => _settings(module: module),
  ),
];

Future<ProviderContainer> _open(
  WidgetTester tester,
  FakePhotosRepository photos, {
  String? route,
  bool module = true,
  bool guardian = true,
  SettingsView view = SettingsView.basic,
}) async {
  final container = await pumpApp(
    tester,
    locale: const Locale('en'),
    size: const Size(390, 2400),
    overrides: _overrides(
      photos,
      module: module,
      guardian: guardian,
      view: view,
    ),
  );
  if (route != null) {
    container.read(routerProvider).go(route);
    await tester.pumpAndSettle();
  }
  return container;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _key(String key) => find.byKey(ValueKey(key));

void main() {
  group('the settings page', () {
    testWidgets('a guardian sees the source, its album and the switches', (
      tester,
    ) async {
      await _open(tester, _photos(), route: Routes.settingsPhotos);
      expect(find.text(_en.photosEveryoneSees), findsOneWidget);
      expect(find.text('Immich'), findsOneWidget);
      expect(find.text(_en.photosConnected), findsOneWidget);
      expect(
        find.text('${_en.photosAddress}: https://photos.example.org'),
        findsOneWidget,
      );
      expect(find.text(_en.photosKeyHint('abcd')), findsOneWidget);
      expect(find.text(_en.photosAllPhotos), findsOneWidget);
      expect(_key('photo-test'), findsOneWidget);
      expect(_key('photo-disconnect'), findsOneWidget);
      // Basic: the two switches; the two numbers wait under Advanced.
      expect(_key('setting-photos.screensaver'), findsOneWidget);
      expect(_key('setting-photos.memories'), findsOneWidget);
      expect(_key('setting-photos.screensaver_minutes'), findsNothing);
      expect(_key('setting-photos.trip_weeks'), findsNothing);
      expect(find.text(_en.settingPhotosScreensaverTitle), findsOneWidget);
    });

    testWidgets('Advanced adds the minutes and the weeks', (tester) async {
      await _open(
        tester,
        _photos(),
        route: Routes.settingsPhotos,
        view: SettingsView.advanced,
      );
      expect(_key('setting-photos.screensaver_minutes'), findsOneWidget);
      expect(_key('setting-photos.trip_weeks'), findsOneWidget);
      expect(find.text(_en.settingUnitMinutes(5)), findsOneWidget);
      expect(find.text(_en.settingUnitWeeksOrOff(4)), findsOneWidget);
    });

    testWidgets('a guardian connects a library with its address and key', (
      tester,
    ) async {
      final photos = _photos(sources: const []);
      await _open(tester, photos, route: Routes.settingsPhotos);
      expect(find.text(_en.photosNotConnected), findsOneWidget);
      final connect = find.descendant(
        of: _key('photo-connect'),
        matching: find.byType(FilledButton),
        matchRoot: true,
      );
      expect(tester.widget<FilledButton>(connect).onPressed, isNull);

      await tester.enterText(
        _key('photo-address'),
        'https://fotos.example.org',
      );
      await tester.enterText(_key('photo-key'), 'secret-key');
      await tester.pump();
      await _tap(tester, _key('photo-connect'));

      expect(photos.written.single, {
        'provider': 'immich',
        'enabled': true,
        'base_url': 'https://fotos.example.org',
        'key': 'secret-key',
      });
      // Tested at once, and the card shows the connected source.
      expect(photos.calls, contains('test'));
      expect(find.text(_en.photosTestOk), findsOneWidget);
      expect(find.text(_en.photosConnected), findsOneWidget);
    });

    testWidgets('a failed test names the reason', (tester) async {
      final photos = _photos()
        ..testResult = const PhotoTestResult(ok: false, error: 'unauthorized');
      await _open(tester, photos, route: Routes.settingsPhotos);
      await _tap(tester, _key('photo-test'));
      expect(find.text(_en.photosErrKey), findsOneWidget);

      photos.testResult = const PhotoTestResult(
        ok: false,
        error: 'forbidden_host',
      );
      await _tap(tester, _key('photo-test'));
      expect(find.text(_en.photosErrAddress), findsOneWidget);
    });

    testWidgets('the album is chosen from the library\'s albums', (
      tester,
    ) async {
      final photos = _photos();
      await _open(tester, photos, route: Routes.settingsPhotos);
      await _tap(tester, _key('photo-album'));
      expect(_key('photo-album-all'), findsOneWidget);
      await _tap(tester, _key('photo-album-al-1'));
      expect(photos.written.single, {
        'provider': 'immich',
        'enabled': null,
        'base_url': null,
        'key': null,
        'album': 'al-1',
      });
      expect(find.text('Familie'), findsOneWidget);
    });

    testWidgets('disconnecting asks first, then removes the key', (
      tester,
    ) async {
      final photos = _photos();
      await _open(tester, photos, route: Routes.settingsPhotos);
      await _tap(tester, _key('photo-disconnect'));
      expect(find.text(_en.photosDisconnectAsk('Immich')), findsOneWidget);
      await _tap(tester, _key('photo-disconnect-confirm'));
      expect(photos.written.single, {
        'provider': 'immich',
        'enabled': false,
        'base_url': null,
        'key': '',
      });
      expect(find.text(_en.photosNotConnected), findsOneWidget);
    });

    testWidgets('an adult who is not a guardian reads the state', (
      tester,
    ) async {
      final photos = _photos();
      await _open(
        tester,
        photos,
        route: Routes.settingsPhotos,
        guardian: false,
      );
      expect(find.text(_en.photosConnected), findsOneWidget);
      expect(find.text(_en.photosAllPhotos), findsOneWidget);
      expect(_key('photo-test'), findsNothing);
      expect(_key('photo-disconnect'), findsNothing);
      expect(_key('photo-address'), findsNothing);
      expect(_key('photo-key'), findsNothing);
      // Neither the address nor the key's end is asked for or shown.
      expect(_key('photo-address-line'), findsNothing);
      expect(find.text(_en.photosKeyHint('abcd')), findsNothing);
      expect(photos.calls, isNot(contains('addresses')));
      // The album cannot be changed.
      await _tap(tester, _key('photo-album'));
      expect(photos.calls, isNot(contains('albums')));
    });

    testWidgets('an adult without a guardian sees no fields for a new source', (
      tester,
    ) async {
      await _open(
        tester,
        _photos(sources: const []),
        route: Routes.settingsPhotos,
        guardian: false,
      );
      expect(find.text(_en.photosNotConnected), findsOneWidget);
      expect(_key('photo-connect'), findsNothing);
    });

    testWidgets('the group is on the top page only while the module is on', (
      tester,
    ) async {
      await _open(tester, _photos(), route: Routes.settings);
      expect(find.text(_en.modulePhotosName), findsOneWidget);
      expect(find.text(_en.settingsGroupPhotosSubtitle), findsOneWidget);
    });

    testWidgets('with the module off there is no group and nothing is asked', (
      tester,
    ) async {
      final photos = _photos();
      await _open(tester, photos, route: Routes.settings, module: false);
      expect(find.text(_en.settingsGroupPhotosSubtitle), findsNothing);
      expect(photos.calls, isEmpty);
    });
  });

  group('memories and the viewer', () {
    testWidgets(
      'Today shows the card with today\'s sets; a tap opens the viewer',
      (tester) async {
        await _open(tester, _photos());
        expect(_key('photo-memories'), findsOneWidget);
        expect(find.text(_en.photosMemories), findsOneWidget);
        expect(
          find.text(
            '${_en.photosYearsAgo(1)} · ${_en.photosYearsAgo(3)} · Tessin',
          ),
          findsOneWidget,
        );
        // One picture of each set before a second of any: four small pictures.
        for (final id in ['m1', 'm3', 't1', 'm2']) {
          expect(_key('photo-immich/$id'), findsOneWidget);
        }

        await _tap(tester, _key('photo-memories'));
        expect(_key('photo-viewer-pages'), findsOneWidget);
        expect(
          find.text('${_en.photosYearsAgo(1)} · Dec 13, 2025'),
          findsOneWidget,
        );
      },
    );

    testWidgets('a day without pictures shows no card', (tester) async {
      final photos = _photos()
        ..memorySets = const []
        ..rangePhotos = const [];
      await _open(tester, photos);
      expect(_key('photo-memories'), findsNothing);
    });

    testWidgets('with the module off there is no card and no viewer', (
      tester,
    ) async {
      final photos = _photos();
      final container = await _open(tester, photos, module: false);
      expect(_key('photo-memories'), findsNothing);
      container.read(routerProvider).go(Routes.photosView);
      await tester.pumpAndSettle();
      expect(_key('photo-viewer-pages'), findsNothing);
      expect(photos.calls, isEmpty);
    });

    testWidgets('the viewer pages through the sets and closes', (tester) async {
      final container = await _open(tester, _photos());
      await _tap(tester, _key('photo-memories'));
      String caption() =>
          tester.widget<Text>(_key('photo-viewer-caption')).data!;
      expect(caption(), '${_en.photosYearsAgo(1)} · Dec 13, 2025');
      // The second picture of the first set, then the next set, then the trip.
      for (final expected in [
        '${_en.photosYearsAgo(1)} · Dec 13, 2025',
        '${_en.photosYearsAgo(3)} · Dec 13, 2023',
        'Tessin · Nov 28, 2026',
      ]) {
        await tester.drag(_key('photo-viewer-pages'), const Offset(-380, 0));
        await tester.pumpAndSettle();
        expect(caption(), expected);
      }
      // Read-only: a close button and nothing else to press.
      expect(find.byType(IconButton), findsOneWidget);
      await _tap(tester, _key('photo-viewer-close'));
      expect(_key('photo-viewer-pages'), findsNothing);
      expect(
        container
            .read(routerProvider)
            .routerDelegate
            .currentConfiguration
            .uri
            .path,
        Routes.home,
      );
    });

    testWidgets('a picture that cannot be loaded leaves a quiet mark', (
      tester,
    ) async {
      final photos = _photos()..failingImages.add('m1');
      await _open(tester, photos);
      expect(_key('photo-failed'), findsOneWidget);
      expect(_key('photo-immich/m2'), findsOneWidget);
    });
  });

  group('a trip\'s pictures', () {
    testWidgets('a trip that has begun shows Fotos; a tap opens the viewer', (
      tester,
    ) async {
      final photos = _photos();
      await _open(tester, photos, route: Routes.tripPath('ticino'));
      expect(_key('photo-range'), findsOneWidget);
      expect(find.text(_en.modulePhotosName), findsOneWidget);
      // The whole trip, up to 200 pictures.
      expect(photos.calls, contains('range:2026-11-27..2026-12-03:200'));
      await _tap(tester, _key('photo-range-1'));
      expect(find.text('Tessin · Nov 29, 2026'), findsOneWidget);
    });

    testWidgets('with the photos off the trip page has no such section', (
      tester,
    ) async {
      final photos = _photos();
      await _open(
        tester,
        photos,
        route: Routes.tripPath('ticino'),
        module: false,
      );
      expect(find.text('Tessin'), findsWidgets);
      expect(_key('photo-range'), findsNothing);
      expect(photos.calls, isEmpty);
    });
  });

  group('the slideshow', () {
    Future<({ProviderContainer container, List<int> ended})> show(
      WidgetTester tester,
      FakePhotosRepository photos,
    ) async {
      final ended = <int>[];
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: _overrides(photos),
      );
      addTearDown(container.dispose);
      await tester.runAsync(() async {
        await container.read(sessionStateProvider.future);
        await container.read(householdSettingsProvider.future);
      });
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.build(UiRegister.kiosk, Shade.light),
            home: PhotoSlideshow(onEnd: () => ended.add(1)),
          ),
        ),
      );
      return (container: container, ended: ended);
    }

    String? caption(WidgetTester tester) {
      final found = _key('photo-slideshow-caption');
      return found.evaluate().isEmpty ? null : tester.widget<Text>(found).data;
    }

    // The picture on screen.
    Key? shown(WidgetTester tester) => tester
        .widgetList<SizedBox>(
          find.byWidgetPredicate(
            (w) =>
                w is SizedBox &&
                '${w.key}'.contains('photo-slide-') &&
                !'${w.key}'.contains('slideshow'),
          ),
        )
        .lastOrNull
        ?.key;

    // A picture is shown once it is decoded, or after two seconds at the latest.
    Future<void> settle(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 2));
    }

    testWidgets('today\'s sets first, a new picture every twenty seconds', (
      tester,
    ) async {
      final photos = _photos();
      final s = await show(tester, photos);
      await settle(tester);
      expect(caption(tester), '${_en.photosYearsAgo(1)} · Dec 13, 2025');
      expect(_key('photo-slide-immich/m1'), findsOneWidget);
      expect(_key('photo-slideshow-clock'), findsOneWidget);
      // Fitted inside the screen, never cropped.
      expect(
        tester
            .widget<Image>(
              find.descendant(
                of: _key('photo-slide-immich/m1'),
                matching: find.byType(Image),
              ),
            )
            .fit,
        BoxFit.contain,
      );

      final interval = s.container.read(photoSlideIntervalProvider);
      expect(interval, const Duration(seconds: 20));
      final seen = <String?>[];
      for (var i = 0; i < 6; i++) {
        // A second at a time until the next picture is there: a picture already
        // decoded shows at once, another after up to two seconds.
        final before = shown(tester);
        for (var second = 0; second < 30 && shown(tester) == before; second++) {
          await tester.pump(const Duration(seconds: 1));
        }
        expect(shown(tester), isNot(before));
        seen.add(caption(tester));
      }
      expect(seen.take(4), [
        '${_en.photosYearsAgo(1)} · Dec 13, 2025',
        '${_en.photosYearsAgo(3)} · Dec 13, 2023',
        'Tessin · Nov 28, 2026',
        'Tessin · Nov 29, 2026',
      ]);
      // Then random pictures, thirty asked at a time, with the date alone.
      expect(photos.calls, contains('random:30'));
      expect(seen.last, 'Dec 13, 2023');
      expect(s.ended, isEmpty);
      // The large size only.
      expect(
        photos.calls.where((c) => c.startsWith('image')),
        everyElement(endsWith(':preview')),
      );
    });

    testWidgets('a picture that fails to load is skipped', (tester) async {
      final photos = _photos()..failingImages.add('m1');
      final s = await show(tester, photos);
      await settle(tester);
      expect(_key('photo-slide-immich/m2'), findsOneWidget);
      expect(s.ended, isEmpty);
    });

    testWidgets('a source that fails altogether ends it', (tester) async {
      final photos = _photos()
        ..memorySets = const []
        ..rangePhotos = const []
        ..failingActions.add('random');
      final s = await show(tester, photos);
      await settle(tester);
      expect(s.ended, [1]);
    });

    testWidgets('pictures that all fail end it after three', (tester) async {
      final photos = _photos()..failingImages.addAll(['m1', 'm2', 'm3']);
      final s = await show(tester, photos);
      await settle(tester);
      expect(s.ended, [1]);
      expect(photos.calls.where((c) => c.startsWith('image')).length, 3);
    });
  });
}
