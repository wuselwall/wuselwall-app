import 'dart:convert';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wuselwall/core/error/failure.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/supabase/api_client.dart';
import 'package:wuselwall/features/photos/data/photos_repository.dart';
import 'package:wuselwall/features/photos/domain/photo_models.dart';

import '../support/fake_photos.dart';
import 'trips_repository_test.dart' show Sent;

({PhotosRepository repo, List<Sent> sent}) fixture(
  (int, Object?) Function(Sent request) answer,
) {
  final sent = <Sent>[];
  final client = MockClient((req) async {
    final s = Sent(
      req.method,
      req.url,
      req.body.isEmpty ? null : jsonDecode(req.body),
    );
    sent.add(s);
    final (status, json) = answer(s);
    return http.Response(
      jsonEncode(json),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
      request: req,
    );
  });
  return (
    repo: PhotosRepository(
      ApiClient(
        SupabaseClient(
          'http://localhost:54321',
          'anon-key',
          httpClient: client,
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      ),
    ),
    sent: sent,
  );
}

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  test('the sources are read from the view, without an address', () async {
    final f = fixture(
      (r) => (
        200,
        [
          {
            'provider': 'immich',
            'enabled': true,
            'album_id': null,
            'album_name': null,
            'has_key': true,
            'key_hint': 'abcd',
            'last_ok_at': null,
            'last_error': 'timeout',
            'calls_today': 4,
            'updated_at': '2026-12-13T08:00:00Z',
          },
        ],
      ),
    );
    final source = (await f.repo.sources()).unwrap().single;
    expect(f.sent.single.path, '/rest/v1/photo_sources');
    expect(source.connected, isTrue);
    expect(source.lastError, 'timeout');
  });

  test('a guardian reads the addresses', () async {
    final f = fixture(
      (r) => (
        200,
        [
          {'provider': 'immich', 'base_url': 'https://photos.example.org'},
        ],
      ),
    );
    expect((await f.repo.addresses(actor: 'p1')).unwrap(), {
      'immich': 'https://photos.example.org',
    });
    expect(f.sent.single.path, '/rest/v1/rpc/photo_source_admin');
    expect(f.sent.single.params, {'p_actor': 'p1'});
  });

  test('a write sends only what changes', () async {
    final f = fixture((r) => (200, null));
    await f.repo.setSource(
      actor: 'p1',
      provider: 'immich',
      enabled: true,
      baseUrl: 'https://photos.example.org',
      key: 'secret',
    );
    await f.repo.setSource(
      actor: null,
      provider: 'immich',
      album: const PhotoAlbum(id: 'al-1', name: 'Familie'),
      setAlbum: true,
    );
    await f.repo.setSource(actor: null, provider: 'immich', setAlbum: true);
    await f.repo.setSource(
      actor: null,
      provider: 'immich',
      enabled: false,
      key: '',
    );
    expect(f.sent.map((s) => s.path).toSet(), {
      '/rest/v1/rpc/photo_source_set',
    });
    expect(f.sent.map((s) => (s.params as Map)['p_config']), [
      {
        'enabled': true,
        'base_url': 'https://photos.example.org',
        'key': 'secret',
      },
      {
        'album': {'id': 'al-1', 'name': 'Familie'},
      },
      {'album': null},
      {'enabled': false, 'key': ''},
    ]);
  });

  test('the lists are asked of the photos function', () async {
    final f = fixture(
      (r) => switch ((r.params as Map)['action']) {
        'catalogue' => (
          200,
          {
            'providers': [
              {'id': 'immich', 'name': 'Immich', 'needs_address': true},
            ],
          },
        ),
        'memories' => (
          200,
          {
            'sets': [
              {
                'years_ago': 3,
                'photos': [
                  {
                    'provider': 'immich',
                    'id': 'a',
                    'taken_at': '2023-12-13T09:00:00',
                  },
                ],
              },
            ],
          },
        ),
        'image' => (
          200,
          {'image_base64': base64Encode(onePixelPng), 'mime': 'image/png'},
        ),
        'test' => (200, {'ok': false, 'error': 'unauthorized'}),
        'albums' => (
          200,
          {
            'albums': [
              {'id': 'al-1', 'name': 'Familie', 'count': 9},
            ],
          },
        ),
        _ => (
          200,
          {
            'photos': [
              {
                'provider': 'immich',
                'id': 'b',
                'taken_at': '2026-07-02T09:00:00',
              },
            ],
          },
        ),
      },
    );
    expect((await f.repo.catalogue()).unwrap().single.id, 'immich');
    expect(
      (await f.repo.memories(date: DateTime(2026, 12, 13)))
          .unwrap()
          .single
          .yearsAgo,
      3,
    );
    expect(
      (await f.repo.range(
        from: DateTime(2026, 7, 1),
        to: DateTime(2026, 7, 9),
        limit: 200,
        actor: 'p1',
      )).unwrap().single.id,
      'b',
    );
    expect((await f.repo.random()).unwrap().single.id, 'b');
    final image = (await f.repo.image(
      photo: photo('a'),
      size: PhotoSize.preview,
    )).unwrap();
    expect(image.bytes, onePixelPng);
    expect(
      (await f.repo.test(provider: 'immich')).unwrap().error,
      'unauthorized',
    );
    expect((await f.repo.albums(provider: 'immich')).unwrap().single.count, 9);

    expect(f.sent.map((s) => s.path).toSet(), {'/functions/v1/photos'});
    expect(f.sent.map((s) => s.params), [
      {'action': 'catalogue'},
      // The wall and a personal phone send no acting profile.
      {'action': 'memories', 'date': '2026-12-13'},
      {
        'action': 'range',
        'from': '2026-07-01',
        'to': '2026-07-09',
        'limit': 200,
        'actor_profile_id': 'p1',
      },
      {'action': 'random', 'count': 30},
      {'action': 'image', 'provider': 'immich', 'id': 'a', 'size': 'preview'},
      {'action': 'test', 'provider': 'immich'},
      {'action': 'albums', 'provider': 'immich'},
    ]);
  });

  test('the function\'s refusals keep their word and have a message', () async {
    for (final (status, code, message) in [
      (409, 'photos_off', en.errPhotosOff),
      (409, 'photos_key_missing', en.errPhotosKeyMissing),
      (429, 'photos_limit', en.errPhotosLimit),
      (502, 'photos_failed', en.errPhotosFailed),
    ]) {
      final f = fixture((r) => (status, {'error': code}));
      final failure = (await f.repo.random()).failureOrNull!;
      expect(failure.code, code);
      expect(failure.message(en), message);
    }
  });

  test('the database\'s refusals are typed failures', () async {
    final invalid = fixture(
      (r) => (
        400,
        {'code': 'P0001', 'message': 'WW-PHO-001', 'hint': 'photo_invalid'},
      ),
    );
    final failure = (await invalid.repo.setSource(
      actor: null,
      provider: 'immich',
      baseUrl: 'http://plain.example.org',
    )).failureOrNull!;
    expect(failure, isA<ValidationFailure>());
    expect(failure.message(en), en.errPhotoInvalid);

    final forbidden = fixture(
      (r) => (
        403,
        {
          'error': 'guardian_required',
          'code': '42501',
          'hint': 'guardian_required',
        },
      ),
    );
    expect(
      (await forbidden.repo.albums(provider: 'immich')).failureOrNull,
      isA<PermissionFailure>(),
    );

    final off = fixture((r) => (400, {'code': 'P0001', 'hint': 'module_off'}));
    expect(
      (await off.repo.memories(date: DateTime(2026))).failureOrNull!
          .message(en),
      en.errModuleOff,
    );
  });

  test('no network is a network failure', () async {
    final repo = PhotosRepository(
      ApiClient(
        SupabaseClient(
          'http://localhost:54321',
          'anon-key',
          httpClient: MockClient(
            (_) async => throw http.ClientException('offline'),
          ),
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      ),
    );
    expect((await repo.random()).failureOrNull, isA<NetworkFailure>());
  });
}
