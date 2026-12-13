import 'dart:io';
import 'dart:typed_data';

import 'package:wuselwall/core/error/failure.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/features/photos/data/photos_repository.dart';
import 'package:wuselwall/features/photos/domain/photo_models.dart';

/// A real picture of one transparent pixel, so `Image.memory` has something to decode.
final onePixelPng = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

/// A real picture of [width] × [height] pixels, a sky running from [top] to [bottom]
/// (0xRRGGBB), so a golden shows a picture and not an empty frame.
Uint8List skyPng({
  int width = 48,
  int height = 32,
  int top = 0x5B8DD9,
  int bottom = 0xF2C879,
}) {
  final raw = BytesBuilder();
  for (var y = 0; y < height; y++) {
    raw.addByte(0);
    final t = height == 1 ? 0.0 : y / (height - 1);
    for (var x = 0; x < width; x++) {
      for (final shift in const [16, 8, 0]) {
        final a = (top >> shift) & 0xFF;
        final b = (bottom >> shift) & 0xFF;
        raw.addByte((a + (b - a) * t).round());
      }
    }
  }
  List<int> be(int v) => [
    v >> 24 & 0xFF,
    v >> 16 & 0xFF,
    v >> 8 & 0xFF,
    v & 0xFF,
  ];
  int crc(List<int> bytes) {
    var c = 0xFFFFFFFF;
    for (final byte in bytes) {
      c ^= byte;
      for (var k = 0; k < 8; k++) {
        c = c.isOdd ? 0xEDB88320 ^ (c >> 1) : c >> 1;
      }
    }
    return c ^ 0xFFFFFFFF;
  }

  final png = BytesBuilder()
    ..add(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  void chunk(String type, List<int> data) {
    final body = [...type.codeUnits, ...data];
    png
      ..add(be(data.length))
      ..add(body)
      ..add(be(crc(body)));
  }

  chunk('IHDR', [...be(width), ...be(height), 8, 2, 0, 0, 0]);
  chunk('IDAT', zlib.encode(raw.takeBytes()));
  chunk('IEND', const []);
  return png.takeBytes();
}

Photo photo(String id, [DateTime? takenAt]) => Photo(
  provider: 'immich',
  id: id,
  takenAt: takenAt ?? DateTime(2023, 12, 13, 14, 30),
);

const immichInfo = PhotoProviderInfo(id: 'immich', name: 'Immich');

const immichConnected = PhotoSource(
  provider: 'immich',
  enabled: true,
  hasKey: true,
  keyHint: 'abcd',
);

/// An in-memory photo source that records what it was asked.
class FakePhotosRepository implements PhotosRepository {
  FakePhotosRepository({
    List<PhotoSource> sources = const [immichConnected],
    this.memorySets = const [],
    this.rangePhotos = const [],
    this.randomPhotos = const [],
    this.albumList = const [],
    this.testResult = const PhotoTestResult(ok: true),
    Uint8List? picture,
  }) : picture = picture ?? onePixelPng,
       sourceList = [...sources];

  List<PhotoSource> sourceList;
  List<PhotoSet> memorySets;
  List<Photo> rangePhotos;
  List<Photo> randomPhotos;
  List<PhotoAlbum> albumList;
  PhotoTestResult testResult;

  /// What every picture looks like.
  final Uint8List picture;

  /// Fails every call with this.
  Failure? failure;

  /// The ids of pictures that cannot be loaded.
  final failingImages = <String>{};

  /// Every call, as `action` or `action:detail`.
  final calls = <String>[];
  final written = <Map<String, Object?>>[];

  /// The actions (`memories`, `range`, `random`) that fail with `photos_failed`.
  final failingActions = <String>{};

  Result<T> _answer<T>(String call, T value) {
    calls.add(call);
    if (failingActions.contains(call.split(':').first)) {
      return const Err(UnknownFailure(code: 'photos_failed'));
    }
    return failure == null ? Ok(value) : Err(failure!);
  }

  @override
  Future<Result<List<PhotoProviderInfo>>> catalogue() async =>
      _answer('catalogue', const [immichInfo]);

  @override
  Future<Result<List<PhotoSource>>> sources() async =>
      _answer('sources', [...sourceList]);

  @override
  Future<Result<Map<String, String>>> addresses({
    required String? actor,
  }) async => _answer('addresses', {
    for (final s in sourceList) s.provider: 'https://photos.example.org',
  });

  @override
  Future<Result<void>> setSource({
    required String? actor,
    required String provider,
    bool? enabled,
    String? baseUrl,
    String? key,
    PhotoAlbum? album,
    bool setAlbum = false,
  }) async {
    written.add({
      'provider': provider,
      'enabled': enabled,
      'base_url': baseUrl,
      'key': key,
      if (setAlbum) 'album': album?.id,
    });
    if (failure != null) return Err(failure!);
    final old = sourceList.where((s) => s.provider == provider).firstOrNull;
    sourceList = [
      for (final s in sourceList)
        if (s.provider != provider) s,
      PhotoSource(
        provider: provider,
        enabled: enabled ?? old?.enabled ?? false,
        hasKey: key == null ? old?.hasKey ?? false : key.isNotEmpty,
        keyHint: key == null ? old?.keyHint : 'abcd',
        albumId: setAlbum ? album?.id : old?.albumId,
        albumName: setAlbum ? album?.name : old?.albumName,
      ),
    ];
    return const Ok(null);
  }

  @override
  Future<Result<PhotoTestResult>> test({
    required String provider,
    String? actor,
  }) async => _answer('test', testResult);

  @override
  Future<Result<List<PhotoAlbum>>> albums({
    required String provider,
    String? actor,
  }) async => _answer('albums', albumList);

  @override
  Future<Result<List<PhotoSet>>> memories({
    required DateTime date,
    String? actor,
  }) async => _answer('memories:${photoDate(date)}', memorySets);

  @override
  Future<Result<List<Photo>>> range({
    required DateTime from,
    required DateTime to,
    int limit = 60,
    String? actor,
  }) async =>
      _answer('range:${photoDate(from)}..${photoDate(to)}:$limit', rangePhotos);

  @override
  Future<Result<List<Photo>>> random({int count = 30, String? actor}) async =>
      _answer('random:$count', randomPhotos);

  @override
  Future<Result<PhotoBytes>> image({
    required Photo photo,
    required PhotoSize size,
    String? actor,
  }) async {
    calls.add('image:${photo.id}:${size.wire}');
    if (failure != null) return Err(failure!);
    if (failingImages.contains(photo.id)) {
      return const Err(UnknownFailure(code: 'photos_failed'));
    }
    return Ok(PhotoBytes(bytes: picture, mime: 'image/png'));
  }
}
