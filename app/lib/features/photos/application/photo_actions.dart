import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/photos/application/photo_providers.dart';
import 'package:wuselwall/features/photos/data/photos_repository.dart';
import 'package:wuselwall/features/photos/domain/photo_models.dart';

/// A guardian's writes and asks about the family's photo source, as the acting profile.
class PhotoActions {
  const PhotoActions(this._ref);

  final Ref _ref;

  PhotosRepository get _repo => _ref.read(photosRepositoryProvider);
  String? get _actor => _ref.read(actingProfileProvider);

  Future<Result<void>> _written(Future<Result<void>> write) async {
    final result = await write;
    if (result.isOk) _ref.invalidate(photoSourcesProvider);
    return result;
  }

  /// Stores the address and the key and switches the source on.
  Future<Result<void>> connect(
    String provider, {
    required String address,
    required String key,
  }) => _written(
    _repo.setSource(
      actor: _actor,
      provider: provider,
      enabled: true,
      baseUrl: address,
      key: key,
    ),
  );

  /// Switches the source off and removes its key: every picture ends at once.
  Future<Result<void>> disconnect(String provider) => _written(
    _repo.setSource(actor: _actor, provider: provider, enabled: false, key: ''),
  );

  /// One album, or the whole library for null.
  Future<Result<void>> setAlbum(String provider, PhotoAlbum? album) => _written(
    _repo.setSource(
      actor: _actor,
      provider: provider,
      album: album,
      setAlbum: true,
    ),
  );

  /// One small real call; reads the state again so the last error is current.
  Future<Result<PhotoTestResult>> test(String provider) async {
    final result = await _repo.test(provider: provider, actor: _actor);
    _ref.invalidate(photoSourcesProvider);
    return result;
  }

  Future<Result<List<PhotoAlbum>>> albums(String provider) =>
      _repo.albums(provider: provider, actor: _actor);
}

final photoActionsProvider = Provider<PhotoActions>(PhotoActions.new);
