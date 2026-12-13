import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:wuselwall/core/error/failure.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/demo/demo_clock.dart';
import 'package:wuselwall/features/photos/data/photos_repository.dart';
import 'package:wuselwall/features/photos/domain/photo_models.dart';

/// The demo family's photo library (specs/32): an Immich source a guardian connected,
/// with the album "Familie" chosen. There is no library and no photograph: every
/// picture is painted here in code (a sky, hills, water, a sun), so the guide's
/// screenshots show no real person and no real place. Memories exist for whatever day
/// the demo is opened on; any range of days has a few pictures a day. Connecting,
/// disconnecting and choosing an album work in memory.
class DemoPhotosRepository implements PhotosRepository {
  DemoPhotosRepository({DateTime Function()? clock, bool connected = true})
    : _clock = clock ?? DemoClock.now,
      _source = connected
          ? const PhotoSource(
              provider: _immich,
              enabled: true,
              hasKey: true,
              keyHint: 'k3y9',
              albumId: 'album-family',
              albumName: 'Familie',
              callsToday: 37,
            )
          : null;

  static const _immich = 'immich';
  static const _address = 'https://fotos.example.org';

  final DateTime Function() _clock;
  PhotoSource? _source;
  String? _baseUrl = _address;
  final _painted = <String, Uint8List>{};

  bool get _connected => _source?.connected ?? false;

  Result<T> _off<T>() => const Err(ConflictFailure(code: 'photos_off'));

  @override
  Future<Result<List<PhotoProviderInfo>>> catalogue() async => const Ok([
    PhotoProviderInfo(
      id: _immich,
      name: 'Immich',
      homepage: 'https://immich.app',
      docsUrl: 'https://immich.app/docs/features/command-line-interface',
    ),
  ]);

  @override
  Future<Result<List<PhotoSource>>> sources() async => Ok([?_source]);

  @override
  Future<Result<Map<String, String>>> addresses({
    required String? actor,
  }) async => Ok({if (_source != null && _baseUrl != null) _immich: _baseUrl!});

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
    final address = baseUrl?.trim();
    if (address != null && !address.startsWith('https://')) {
      return const Err(ValidationFailure(code: 'photo_invalid'));
    }
    final old = _source ?? const PhotoSource(provider: _immich);
    final hasKey = key == null ? old.hasKey : key.isNotEmpty;
    _baseUrl = address ?? _baseUrl;
    _source = PhotoSource(
      provider: _immich,
      enabled: enabled ?? old.enabled,
      hasKey: hasKey,
      keyHint: key == null
          ? old.keyHint
          : key.length >= 4
          ? key.substring(key.length - 4)
          : null,
      albumId: setAlbum ? album?.id : old.albumId,
      albumName: setAlbum ? album?.name : old.albumName,
      callsToday: old.callsToday,
    );
    return const Ok(null);
  }

  @override
  Future<Result<PhotoTestResult>> test({
    required String provider,
    String? actor,
  }) async => Ok(
    _source?.hasKey ?? false
        ? const PhotoTestResult(ok: true)
        : const PhotoTestResult(ok: false, error: 'unauthorized'),
  );

  @override
  Future<Result<List<PhotoAlbum>>> albums({
    required String provider,
    String? actor,
  }) async => const Ok([
    PhotoAlbum(id: 'album-family', name: 'Familie', count: 412),
    PhotoAlbum(id: 'album-holidays', name: 'Ferien', count: 238),
    PhotoAlbum(id: 'album-garden', name: 'Garten', count: 96),
  ]);

  /// Pictures of this date one, three and six years ago.
  @override
  Future<Result<List<PhotoSet>>> memories({
    required DateTime date,
    String? actor,
  }) async {
    if (!_connected) return _off();
    return Ok([
      for (final (years, count) in const [(1, 4), (3, 3), (6, 2)])
        PhotoSet(
          id: 'years-$years',
          yearsAgo: years,
          photos: [
            for (var i = 0; i < count; i++)
              Photo(
                provider: _immich,
                id: 'memory-$years-$i',
                takenAt: DateTime(
                  date.year - years,
                  date.month,
                  date.day,
                  10 + 2 * i,
                  12 * i,
                ),
              ),
          ],
        ),
    ]);
  }

  /// Three pictures for each day of the range.
  @override
  Future<Result<List<Photo>>> range({
    required DateTime from,
    required DateTime to,
    int limit = 60,
    String? actor,
  }) async {
    if (!_connected) return _off();
    final photos = <Photo>[];
    for (
      var day = DateTime(from.year, from.month, from.day);
      !day.isAfter(to) && photos.length < limit;
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      for (var i = 0; i < 3 && photos.length < limit; i++) {
        photos.add(
          Photo(
            provider: _immich,
            id: 'day-${photoDate(day)}-$i',
            takenAt: DateTime(day.year, day.month, day.day, 9 + 4 * i, 20),
          ),
        );
      }
    }
    return Ok(photos);
  }

  var _randomRound = 0;

  @override
  Future<Result<List<Photo>>> random({int count = 30, String? actor}) async {
    if (!_connected) return _off();
    final today = _clock();
    final round = _randomRound++;
    return Ok([
      for (var i = 0; i < count; i++)
        Photo(
          provider: _immich,
          id: 'any-$round-$i',
          takenAt: DateTime(
            today.year - 1 - (i % 5),
            1 + (i * 5 + round) % 12,
            1 + (i * 7) % 27,
            11,
          ),
        ),
    ]);
  }

  @override
  Future<Result<PhotoBytes>> image({
    required Photo photo,
    required PhotoSize size,
    String? actor,
  }) async {
    if (!_connected) return _off();
    final key = '${photo.id}/${size.wire}';
    final bytes = _painted[key] ??= await paintDemoPhoto(photo.id, size);
    return Ok(PhotoBytes(bytes: bytes, mime: 'image/png'));
  }
}

/// A small stable number for [text]: the same picture for the same id on every run.
int _seed(String text) {
  var hash = 0x811c9dc5;
  for (final unit in text.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
  }
  return hash;
}

/// A painted landscape as PNG bytes: a sky by the time of day, a sun or a moon, two or
/// three ranges of hills and sometimes water. Every fourth picture stands upright, so
/// the slideshow and the viewer show a fitted portrait as well.
Future<Uint8List> paintDemoPhoto(String id, PhotoSize size) async {
  final random = math.Random(_seed(id));
  final upright = random.nextInt(4) == 0;
  final long = size == PhotoSize.thumb ? 320 : 1280;
  final short = (long * 2 / 3).round();
  final width = upright ? short : long;
  final height = upright ? long : short;
  final w = width.toDouble();
  final h = height.toDouble();

  // A sky and its land: noon, evening, a clear winter day, a morning by the sea.
  const moods = [
    (
      sky: [ui.Color(0xFF6FB6E8), ui.Color(0xFFCFE9F7)],
      sun: ui.Color(0xFFFFF4C2),
      land: [ui.Color(0xFF7FA66B), ui.Color(0xFF5C8A55), ui.Color(0xFF3F6B45)],
    ),
    (
      sky: [ui.Color(0xFF4B4E8C), ui.Color(0xFFF6A56B)],
      sun: ui.Color(0xFFFFD27A),
      land: [ui.Color(0xFF8A5A6E), ui.Color(0xFF5E3F5C), ui.Color(0xFF33284A)],
    ),
    (
      sky: [ui.Color(0xFF8FC1E3), ui.Color(0xFFEFF6FB)],
      sun: ui.Color(0xFFFFFFFF),
      land: [ui.Color(0xFFE9EEF3), ui.Color(0xFFC3D0DC), ui.Color(0xFF8E9FB3)],
    ),
    (
      sky: [ui.Color(0xFF7CC4D8), ui.Color(0xFFFBE6C4)],
      sun: ui.Color(0xFFFFE9A8),
      land: [ui.Color(0xFFE0C58C), ui.Color(0xFFB99B63), ui.Color(0xFF7D8F5A)],
    ),
  ];
  final mood = moods[random.nextInt(moods.length)];

  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder, ui.Rect.fromLTWH(0, 0, w, h));
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, w, h),
    ui.Paint()
      ..shader = ui.Gradient.linear(
        ui.Offset.zero,
        ui.Offset(0, h * 0.75),
        mood.sky,
      ),
  );
  // The sun, with a soft ring.
  final sun = ui.Offset(
    w * (0.2 + random.nextDouble() * 0.6),
    h * (0.18 + random.nextDouble() * 0.2),
  );
  final radius = math.min(w, h) * 0.07;
  canvas
    ..drawCircle(
      sun,
      radius * 2.2,
      ui.Paint()..color = mood.sun.withValues(alpha: 0.25),
    )
    ..drawCircle(sun, radius, ui.Paint()..color = mood.sun);
  // A few clouds.
  final cloud = ui.Paint()
    ..color = const ui.Color(0xFFFFFFFF).withValues(alpha: 0.7);
  for (var i = 0; i < 3; i++) {
    final at = ui.Offset(
      w * random.nextDouble(),
      h * (0.1 + random.nextDouble() * 0.25),
    );
    final size = w * (0.06 + random.nextDouble() * 0.05);
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromCenter(center: at, width: size * 3, height: size * 0.7),
        ui.Radius.circular(size),
      ),
      cloud,
    );
  }
  // The hills, the far ones first.
  for (final (layer, color) in mood.land.indexed) {
    final base = h * (0.5 + layer * 0.14);
    final swing = h * (0.12 - layer * 0.025);
    final phase = random.nextDouble() * math.pi * 2;
    final waves = 1.2 + random.nextDouble() * 1.6;
    final path = ui.Path()..moveTo(0, h);
    for (var x = 0.0; x <= w; x += w / 48) {
      final t = x / w * math.pi * 2 * waves + phase;
      path.lineTo(x, base - swing * (math.sin(t) + 0.4 * math.sin(2.3 * t)));
    }
    path
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(path, ui.Paint()..color = color);
  }
  // Water in front of half the pictures.
  if (random.nextBool()) {
    canvas.drawRect(
      ui.Rect.fromLTWH(0, h * 0.86, w, h * 0.14),
      ui.Paint()
        ..shader = ui.Gradient.linear(ui.Offset(0, h * 0.86), ui.Offset(0, h), [
          mood.sky.first,
          mood.sky.last,
        ]),
    );
  }

  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  picture.dispose();
  image.dispose();
  return data!.buffer.asUint8List();
}
