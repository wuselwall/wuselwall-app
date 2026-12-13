import 'dart:typed_data';

/// The pictures this device holds, in memory only (ADR-025 "Nothing is copied"): at most
/// [capacity], the one used longest ago leaves first. A picture asked for twice at the
/// same time is fetched once. Nothing here is ever written to the read cache or a file.
class PhotoStore {
  PhotoStore({this.capacity = 40})
    : assert(capacity > 0, 'room for one picture');

  final int capacity;

  // Insertion order is the order of use: a hit moves its entry to the end.
  final _held = <String, Uint8List>{};
  final _loading = <String, Future<Uint8List>>{};

  int get length => _held.length;

  bool holds(String key) => _held.containsKey(key);

  /// The picture under [key] if it is held; counts as a use.
  Uint8List? peek(String key) {
    final bytes = _held.remove(key);
    if (bytes != null) _held[key] = bytes;
    return bytes;
  }

  /// The picture under [key]: the held one, or what [load] brings, which is then held.
  /// A failed load holds nothing, so the next ask tries again.
  Future<Uint8List> fetch(String key, Future<Uint8List> Function() load) {
    final held = peek(key);
    if (held != null) return Future.value(held);
    return _loading[key] ??= load()
        .then((bytes) {
          _put(key, bytes);
          return bytes;
        })
        .whenComplete(() {
          _loading.remove(key);
        });
  }

  void _put(String key, Uint8List bytes) {
    _held.remove(key);
    _held[key] = bytes;
    while (_held.length > capacity) {
      _held.remove(_held.keys.first);
    }
  }

  void clear() => _held.clear();
}
