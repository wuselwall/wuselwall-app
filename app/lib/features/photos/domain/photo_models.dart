import 'dart:convert';

import 'package:flutter/foundation.dart';

Map<String, dynamic> _object(Object? json) =>
    Map<String, dynamic>.from(json! as Map);

List<Map<String, dynamic>> _objects(Object? json) => [
  for (final row in (json as List?) ?? const []) _object(row),
];

/// A local date as the server reads it: `YYYY-MM-DD`.
String photoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// The two sizes a picture is fetched in (specs/32): the small one for a grid or a card,
/// the large one for the viewer and the slideshow. Originals are never fetched.
enum PhotoSize {
  thumb,
  preview;

  String get wire => name;
}

/// One still picture of a source (specs/32 "Words"): an opaque id of the library, and the
/// local date and time it was taken.
@immutable
class Photo {
  const Photo({
    required this.provider,
    required this.id,
    required this.takenAt,
    this.width,
    this.height,
  });

  /// Null for a row this app cannot read (no id, or a time that is none): such a
  /// picture is left out, never an error for the whole list.
  static Photo? tryFromJson(Map<String, dynamic> json) {
    final provider = json['provider'];
    final id = json['id'];
    final taken = json['taken_at'];
    if (provider is! String ||
        id is! String ||
        id.isEmpty ||
        taken is! String) {
      return null;
    }
    final at = DateTime.tryParse(taken);
    if (at == null) return null;
    return Photo(
      provider: provider,
      id: id,
      // The camera's own clock, without a zone: kept as local wall time.
      takenAt: DateTime(
        at.year,
        at.month,
        at.day,
        at.hour,
        at.minute,
        at.second,
      ),
      width: (json['width'] as num?)?.toInt(),
      height: (json['height'] as num?)?.toInt(),
    );
  }

  static List<Photo> listFromJson(Object? json) => [
    for (final row in _objects(json)) ?tryFromJson(row),
  ];

  final String provider;
  final String id;
  final DateTime takenAt;
  final int? width;
  final int? height;

  /// What tells two pictures apart, across sources.
  String get key => '$provider/$id';

  @override
  bool operator ==(Object other) =>
      other is Photo && other.provider == provider && other.id == id;

  @override
  int get hashCode => Object.hash(provider, id);
}

/// A titled list of pictures the app shows together (specs/32 "Words"): the pictures of
/// this date some years ago ([yearsAgo]), or the ones another module asked for with a
/// [title] of its own (a trip).
@immutable
class PhotoSet {
  const PhotoSet({
    required this.id,
    required this.photos,
    this.title,
    this.yearsAgo,
  }) : assert(title != null || yearsAgo != null, 'a set has a title');

  /// `years-3`, or the id its module gave it.
  final String id;
  final String? title;
  final int? yearsAgo;
  final List<Photo> photos;
}

/// The memories of a date (action `memories`): one set per earlier year, newest first.
/// Sets without a picture are dropped.
List<PhotoSet> memorySetsFromJson(Object? json) => [
  for (final row in _objects(_object(json)['sets']))
    if ((row['years_ago'] as num?)?.toInt() case final years? when years > 0)
      if (Photo.listFromJson(row['photos']) case final photos
          when photos.isNotEmpty)
        PhotoSet(id: 'years-$years', yearsAgo: years, photos: photos),
];

/// A picture's bytes as the server passed them on (action `image`).
@immutable
class PhotoBytes {
  const PhotoBytes({required this.bytes, required this.mime});

  factory PhotoBytes.fromJson(Map<String, dynamic> json) => PhotoBytes(
    bytes: base64Decode(json['image_base64'] as String),
    mime: json['mime'] as String? ?? 'image/jpeg',
  );

  final Uint8List bytes;
  final String mime;
}

/// A kind of photo library the server knows (action `catalogue`): one plug-in.
@immutable
class PhotoProviderInfo {
  const PhotoProviderInfo({
    required this.id,
    required this.name,
    this.homepage = '',
    this.keyUrl,
    this.needsKey = true,
    this.needsAddress = true,
    this.docsUrl,
  });

  factory PhotoProviderInfo.fromJson(Map<String, dynamic> json) =>
      PhotoProviderInfo(
        id: json['id'] as String,
        name: json['name'] as String? ?? json['id'] as String,
        homepage: json['homepage'] as String? ?? '',
        keyUrl: json['key_url'] as String?,
        needsKey: json['needs_key'] as bool? ?? true,
        needsAddress: json['needs_address'] as bool? ?? true,
        docsUrl: json['docs_url'] as String?,
      );

  final String id;

  /// The library's own name; not translated.
  final String name;
  final String homepage;
  final String? keyUrl;

  /// The library is read with a key a guardian stores.
  final bool needsKey;

  /// A guardian types the library's address (a self-hosted library).
  final bool needsAddress;

  /// Where a guardian reads how to make a key.
  final String? docsUrl;
}

/// What the household did with one kind of library (`api.photo_sources`): never the
/// address, never the key.
@immutable
class PhotoSource {
  const PhotoSource({
    required this.provider,
    this.enabled = false,
    this.albumId,
    this.albumName,
    this.hasKey = false,
    this.keyHint,
    this.lastOkAt,
    this.lastError,
    this.callsToday = 0,
  });

  factory PhotoSource.fromJson(Map<String, dynamic> json) => PhotoSource(
    provider: json['provider'] as String,
    enabled: json['enabled'] as bool? ?? false,
    albumId: json['album_id'] as String?,
    albumName: json['album_name'] as String?,
    hasKey: json['has_key'] as bool? ?? false,
    keyHint: json['key_hint'] as String?,
    lastOkAt: json['last_ok_at'] == null
        ? null
        : DateTime.tryParse(json['last_ok_at'] as String),
    lastError: json['last_error'] as String?,
    callsToday: (json['calls_today'] as num?)?.toInt() ?? 0,
  );

  final String provider;
  final bool enabled;

  /// The album a guardian chose; null for the whole library.
  final String? albumId;
  final String? albumName;

  /// A key is stored (never readable); [keyHint] is its last four characters.
  final bool hasKey;
  final String? keyHint;
  final DateTime? lastOkAt;

  /// A short code of the last failure (`unauthorized`, `timeout`, `unreachable`,
  /// `forbidden_host`, `http_500`, `bad_answer`); null after a success.
  final String? lastError;
  final int callsToday;

  /// Switched on with a key: the source answers.
  bool get connected => enabled && hasKey;
}

/// An album of a source (action `albums`).
@immutable
class PhotoAlbum {
  const PhotoAlbum({required this.id, required this.name, this.count = 0});

  factory PhotoAlbum.fromJson(Map<String, dynamic> json) => PhotoAlbum(
    id: json['id'] as String,
    name: json['name'] as String? ?? '',
    count: (json['count'] as num?)?.toInt() ?? 0,
  );

  static List<PhotoAlbum> listFromJson(Object? json) => [
    for (final row in _objects(_object(json)['albums']))
      PhotoAlbum.fromJson(row),
  ];

  final String id;
  final String name;
  final int count;
}

/// The outcome of a test (action `test`): works, or the short code of why not.
@immutable
class PhotoTestResult {
  const PhotoTestResult({required this.ok, this.error});

  factory PhotoTestResult.fromJson(Map<String, dynamic> json) =>
      PhotoTestResult(
        ok: json['ok'] as bool? ?? false,
        error: json['error'] as String?,
      );

  final bool ok;
  final String? error;
}

/// Why a source did not answer, as the settings page says it (specs/32 "The settings
/// page").
enum PhotoProblem {
  address,
  key,
  unreachable,
  unexpected;

  /// Reads a plug-in's short code; anything this app does not know is [unexpected].
  static PhotoProblem of(String? code) => switch (code) {
    'forbidden_host' => address,
    'unauthorized' => key,
    'timeout' || 'unreachable' => unreachable,
    _ => unexpected,
  };
}

/// What the family chose for its pictures (the module's four settings, specs/32).
@immutable
class PhotoSettings {
  const PhotoSettings({
    this.screensaver = true,
    this.screensaverMinutes = 5,
    this.memories = true,
    this.tripWeeks = 4,
  });

  /// The slideshow on the idle wall (`photos.screensaver`).
  final bool screensaver;

  /// Minutes without a touch before it starts (`photos.screensaver_minutes`, 2–60).
  final int screensaverMinutes;

  /// Pictures of this date in earlier years (`photos.memories`).
  final bool memories;

  /// How many weeks after its end another module's set stays among today's
  /// (`photos.trip_weeks`, 0–12; 0 for never).
  final int tripWeeks;

  @override
  bool operator ==(Object other) =>
      other is PhotoSettings &&
      other.screensaver == screensaver &&
      other.screensaverMinutes == screensaverMinutes &&
      other.memories == memories &&
      other.tripWeeks == tripWeeks;

  @override
  int get hashCode =>
      Object.hash(screensaver, screensaverMinutes, memories, tripWeeks);
}
