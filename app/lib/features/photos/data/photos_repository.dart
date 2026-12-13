import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/supabase/api_client.dart';
import 'package:wuselwall/core/supabase/supabase_providers.dart';
import 'package:wuselwall/features/photos/domain/photo_models.dart';

Map<String, dynamic> _object(Object? json) =>
    Map<String, dynamic>.from(json! as Map);

/// The server announces photo sources (specs/32). Announced by the migration
/// 20261213110000; a server without it has no part of this module.
const featurePhotos = 'photos';

/// The module's id (ADR-024): the setting `module.photos` switches it.
const photosModuleId = 'photos';

/// The family's photo source (ADR-025, specs/32): what the household connected, and the
/// lists and pictures the `photos` Edge Function passes on. Only the family's server
/// contacts the library; no device learns its key, and only a guardian its address.
///
/// Nothing here is given a cache key: a list or a picture is never written to the read
/// cache or to a file (ADR-025 "Nothing is copied").
///
/// A call fails with `photos_off` (the module is off or no source is switched on),
/// `photos_key_missing`, `photos_limit`, `photos_failed` or `invalid_request`: the
/// failure's `code` is that string. [actor] is the acting profile on a shared device
/// (`actor_profile_id`), null on a personal one and on the wall with nobody chosen.
class PhotosRepository {
  const PhotosRepository(this._api);

  final ApiClient _api;

  /// The kinds of library the server knows (any signed-in device).
  Future<Result<List<PhotoProviderInfo>>> catalogue() => _call(
    {'action': 'catalogue'},
    null,
    (json) => [
      for (final row in (json['providers'] as List?) ?? const [])
        PhotoProviderInfo.fromJson(_object(row)),
    ],
  );

  /// What the household did with each kind (`api.photo_sources`): no address, no key.
  Future<Result<List<PhotoSource>>> sources() =>
      _api.select('photo_sources', parse: PhotoSource.fromJson);

  /// The address of each source, for a guardian (`api.photo_source_admin`): provider →
  /// address.
  Future<Result<Map<String, String>>> addresses({required String? actor}) =>
      _api.rpc(
        'photo_source_admin',
        params: {'p_actor': actor},
        parse: (json) => {
          for (final row in (json as List?) ?? const [])
            if (_object(row) case {
              'provider': final String provider,
              'base_url': final String url,
            })
              provider: url,
        },
      );

  /// Changes the household's source of kind [provider]; only the given parts change. A
  /// guardian only. [key]: a string stores it, `''` removes it, null keeps it. [album]
  /// is written only with [setAlbum]: null then means the whole library.
  Future<Result<void>> setSource({
    required String? actor,
    required String provider,
    bool? enabled,
    String? baseUrl,
    String? key,
    PhotoAlbum? album,
    bool setAlbum = false,
  }) => _api.rpc(
    'photo_source_set',
    params: {
      'p_actor': actor,
      'p_provider': provider,
      'p_config': {
        'enabled': ?enabled,
        'base_url': ?baseUrl,
        'key': ?key,
        if (setAlbum)
          'album': album == null ? null : {'id': album.id, 'name': album.name},
      },
    },
    parse: (_) {},
  );

  /// One small real call with the stored address and key (a guardian).
  Future<Result<PhotoTestResult>> test({
    required String provider,
    String? actor,
  }) => _call(
    {'action': 'test', 'provider': provider},
    actor,
    PhotoTestResult.fromJson,
  );

  /// The albums of the source, by name (a guardian).
  Future<Result<List<PhotoAlbum>>> albums({
    required String provider,
    String? actor,
  }) => _call(
    {'action': 'albums', 'provider': provider},
    actor,
    PhotoAlbum.listFromJson,
  );

  /// The pictures taken on [date]'s day and month in earlier years, one set per year,
  /// the newest year first.
  Future<Result<List<PhotoSet>>> memories({
    required DateTime date,
    String? actor,
  }) => _call(
    {'action': 'memories', 'date': photoDate(date)},
    actor,
    memorySetsFromJson,
  );

  /// The pictures taken from [from] to [to] (local dates, at most 60 days), oldest
  /// first, at most [limit] (1–200).
  Future<Result<List<Photo>>> range({
    required DateTime from,
    required DateTime to,
    int limit = 60,
    String? actor,
  }) => _call(
    {
      'action': 'range',
      'from': photoDate(from),
      'to': photoDate(to),
      'limit': limit,
    },
    actor,
    (json) => Photo.listFromJson(json['photos']),
  );

  /// [count] pictures of the source, at random (1–50).
  Future<Result<List<Photo>>> random({int count = 30, String? actor}) => _call(
    {'action': 'random', 'count': count},
    actor,
    (json) => Photo.listFromJson(json['photos']),
  );

  /// One picture in one size, passed on by the server.
  Future<Result<PhotoBytes>> image({
    required Photo photo,
    required PhotoSize size,
    String? actor,
  }) => _call(
    {
      'action': 'image',
      'provider': photo.provider,
      'id': photo.id,
      'size': size.wire,
    },
    actor,
    PhotoBytes.fromJson,
  );

  Future<Result<T>> _call<T>(
    Map<String, dynamic> body,
    String? actor,
    T Function(Map<String, dynamic> json) parse,
  ) => _api.function(
    'photos',
    body: {...body, 'actor_profile_id': ?actor},
    parse: (json) => parse(_object(json)),
  );
}

final photosRepositoryProvider = Provider<PhotosRepository>(
  (ref) => PhotosRepository(ref.watch(apiClientProvider)),
);
