import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/core/error/failure.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/features/photos/application/photo_feed.dart';
import 'package:wuselwall/features/photos/application/photo_providers.dart';
import 'package:wuselwall/features/photos/application/photo_store.dart';
import 'package:wuselwall/features/photos/domain/photo_models.dart';
import 'package:wuselwall/features/trips/contributions/photos.dart';
import 'package:wuselwall/features/trips/domain/trip_models.dart';

import '../support/fake_photos.dart';

void main() {
  group('models', () {
    test('a picture keeps the camera\'s own time, without a zone', () {
      final p = Photo.tryFromJson({
        'provider': 'immich',
        'id': 'a1',
        'taken_at': '2021-07-04T18:05:09',
        'width': 4000,
        'height': 3000,
      })!;
      expect(p.takenAt, DateTime(2021, 7, 4, 18, 5, 9));
      expect(p.takenAt.isUtc, isFalse);
      expect((p.width, p.height), (4000, 3000));
      expect(p.key, 'immich/a1');
    });

    test('a picture this app cannot read is left out, not an error', () {
      expect(
        Photo.listFromJson([
          {'provider': 'immich', 'id': 'ok', 'taken_at': '2020-01-01T00:00:00'},
          {'provider': 'immich', 'id': '', 'taken_at': '2020-01-01T00:00:00'},
          {'provider': 'immich', 'id': 'x', 'taken_at': 'yesterday'},
          {'id': 'x', 'taken_at': '2020-01-01T00:00:00'},
        ]).map((p) => p.id),
        ['ok'],
      );
      expect(Photo.listFromJson(null), isEmpty);
    });

    test('memories are one set per year, without the empty ones', () {
      final sets = memorySetsFromJson({
        'sets': [
          {
            'years_ago': 1,
            'photos': [
              {
                'provider': 'immich',
                'id': 'a',
                'taken_at': '2025-12-13T10:00:00',
              },
            ],
          },
          {'years_ago': 2, 'photos': <Object>[]},
          {
            'years_ago': 5,
            'photos': [
              {
                'provider': 'immich',
                'id': 'b',
                'taken_at': '2021-12-13T10:00:00',
              },
            ],
          },
        ],
      });
      expect(sets.map((s) => (s.id, s.yearsAgo, s.photos.length)), [
        ('years-1', 1, 1),
        ('years-5', 5, 1),
      ]);
      expect(memorySetsFromJson(<String, dynamic>{}), isEmpty);
    });

    test('a source is connected when it is on and has a key', () {
      final s = PhotoSource.fromJson({
        'provider': 'immich',
        'enabled': true,
        'album_id': 'al-1',
        'album_name': 'Familie',
        'has_key': true,
        'key_hint': 'abcd',
        'last_ok_at': '2026-12-13T08:00:00Z',
        'last_error': null,
        'calls_today': 12,
        'updated_at': '2026-12-13T08:00:00Z',
      });
      expect(s.connected, isTrue);
      expect((s.albumName, s.keyHint, s.callsToday), ('Familie', 'abcd', 12));
      expect(
        PhotoSource.fromJson({'provider': 'immich', 'enabled': true}).connected,
        isFalse,
      );
      expect(
        PhotoSource.fromJson({'provider': 'immich', 'has_key': true}).connected,
        isFalse,
      );
    });

    test('the catalogue, the albums and a test are read', () {
      final info = PhotoProviderInfo.fromJson({
        'id': 'immich',
        'name': 'Immich',
        'homepage': 'https://immich.app',
        'key_url': null,
        'needs_key': true,
        'needs_address': true,
        'receives': ['dates', 'album', 'picture_ids'],
        'docs_url': 'https://immich.app/docs',
      });
      expect(
        (info.name, info.needsKey, info.needsAddress, info.docsUrl),
        ('Immich', true, true, 'https://immich.app/docs'),
      );
      expect(
        PhotoAlbum.listFromJson({
          'albums': [
            {'id': 'a', 'name': 'Familie', 'count': 3},
          ],
        }).single.count,
        3,
      );
      expect(PhotoTestResult.fromJson({'ok': true}).ok, isTrue);
      expect(
        PhotoTestResult.fromJson({'ok': false, 'error': 'timeout'}).error,
        'timeout',
      );
    });

    test('a failed test names one of four reasons', () {
      expect(PhotoProblem.of('forbidden_host'), PhotoProblem.address);
      expect(PhotoProblem.of('unauthorized'), PhotoProblem.key);
      expect(PhotoProblem.of('unreachable'), PhotoProblem.unreachable);
      expect(PhotoProblem.of('timeout'), PhotoProblem.unreachable);
      for (final other in ['bad_answer', 'http_500', 'too_large', null]) {
        expect(PhotoProblem.of(other), PhotoProblem.unexpected);
      }
    });

    test('a range is whole days, not ahead of today, at most sixty', () {
      final today = DateTime(2026, 12, 13, 15);
      expect(
        photoRangeUntil(DateTime(2026, 12, 1, 9), DateTime(2026, 12, 7), today),
        (from: DateTime(2026, 12), to: DateTime(2026, 12, 7), limit: 60),
      );
      // A running trip ends today for the pictures.
      expect(
        photoRangeUntil(DateTime(2026, 12, 10), DateTime(2026, 12, 20), today),
        (from: DateTime(2026, 12, 10), to: DateTime(2026, 12, 13), limit: 60),
      );
      // Sixty days, both ends counted.
      final long = photoRangeUntil(
        DateTime(2026, 1, 1),
        DateTime(2026, 6, 30),
        today,
        limit: 200,
      )!;
      expect(long.to, DateTime(2026, 3, 1));
      expect(long.to.difference(long.from).inDays + 1, 60);
      expect(
        photoRangeUntil(DateTime(2026, 12, 14), DateTime(2026, 12, 20), today),
        isNull,
      );
    });
  });

  group('the store', () {
    Uint8List bytes(int n) => Uint8List.fromList([n]);

    test(
      'holds at most its capacity, the least recently used leaves',
      () async {
        final store = PhotoStore(capacity: 3);
        for (var i = 0; i < 3; i++) {
          await store.fetch('p$i', () async => bytes(i));
        }
        // p0 is used again, so p1 is the oldest.
        expect(store.peek('p0'), bytes(0));
        await store.fetch('p3', () async => bytes(3));
        expect(store.length, 3);
        expect(store.holds('p1'), isFalse);
        expect(store.holds('p0'), isTrue);
        expect(store.holds('p3'), isTrue);
      },
    );

    test('the app\'s store holds forty pictures', () async {
      final store = PhotoStore();
      for (var i = 0; i < 100; i++) {
        await store.fetch('p$i', () async => bytes(i % 250));
      }
      expect(store.capacity, 40);
      expect(store.length, 40);
      expect(store.holds('p59'), isFalse);
      expect(store.holds('p60'), isTrue);
    });

    test('a held picture is not loaded again, two asks load once', () async {
      final store = PhotoStore();
      var loads = 0;
      Future<Uint8List> load() async {
        loads++;
        return bytes(7);
      }

      final both = await Future.wait([
        store.fetch('a', load),
        store.fetch('a', load),
      ]);
      expect(both, [bytes(7), bytes(7)]);
      await store.fetch('a', load);
      expect(loads, 1);
    });

    test('a failed load holds nothing and is tried again', () async {
      final store = PhotoStore();
      await expectLater(
        store.fetch('a', () async => throw const NetworkFailure()),
        throwsA(isA<NetworkFailure>()),
      );
      expect(store.holds('a'), isFalse);
      expect(await store.fetch('a', () async => bytes(1)), bytes(1));
    });
  });

  group('the feed', () {
    test('today\'s sets first, each picture once, then random ones', () async {
      final a = photo('a');
      final b = photo('b');
      final sets = [
        PhotoSet(id: 'years-1', yearsAgo: 1, photos: [a, b]),
        PhotoSet(id: 'trip-1', title: 'Tessin', photos: [b, photo('c')]),
      ];
      var asked = 0;
      final feed = PhotoFeed(
        sets: () async => sets,
        random: () async {
          asked++;
          return Ok([photo('r$asked-1'), photo('r$asked-2')]);
        },
      );
      final seen = <(String, String?)>[];
      for (var i = 0; i < 7; i++) {
        final slide = (await feed.next())!;
        seen.add((slide.photo.id, slide.set?.id));
      }
      expect(seen, [
        ('a', 'years-1'),
        ('b', 'years-1'),
        ('c', 'trip-1'),
        ('r1-1', null),
        ('r1-2', null),
        ('r2-1', null),
        ('r2-2', null),
      ]);
    });

    test('a source that fails or is empty ends the feed', () async {
      final failing = PhotoFeed(
        sets: () async => const [],
        random: () async => const Err(UnknownFailure(code: 'photos_failed')),
      );
      expect(await failing.next(), isNull);
      final empty = PhotoFeed(
        sets: () async => const [],
        random: () async => const Ok([]),
      );
      expect(await empty.next(), isNull);
    });
  });

  group('a trip\'s pictures among today\'s sets', () {
    final today = DateTime(2026, 12, 13);
    Trip trip(
      String id,
      DateTime? from,
      DateTime? to, {
      TripStage stage = TripStage.fixed,
    }) =>
        Trip(id: id, title: 'T-$id', stage: stage, startsOn: from, endsOn: to);

    test('running, or over for no longer than the weeks', () {
      final sets = tripPhotoSets(
        [
          trip('ahead', DateTime(2026, 12, 20), DateTime(2026, 12, 27)),
          trip('running', DateTime(2026, 12, 10), DateTime(2026, 12, 16)),
          trip('recent', DateTime(2026, 11, 20), DateTime(2026, 11, 27)),
          // 28 days ago: the last day of four weeks.
          trip('edge', DateTime(2026, 11, 10), DateTime(2026, 11, 15)),
          trip('old', DateTime(2026, 11, 1), DateTime(2026, 11, 14)),
          trip('undated', null, null),
          trip(
            'idea',
            DateTime(2026, 12, 1),
            DateTime(2026, 12, 5),
            stage: TripStage.idea,
          ),
        ],
        today: today,
        weeks: 4,
      );
      expect(sets.map((s) => s.id), [
        'trip-running',
        'trip-recent',
        'trip-edge',
      ]);
      expect(sets.first.title, 'T-running');
      expect(
        (sets.first.from, sets.first.to),
        (DateTime(2026, 12, 10), DateTime(2026, 12, 16)),
      );
    });
  });
}
