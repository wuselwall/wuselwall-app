import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:wuselwall/core/logging/log.dart';
import 'package:wuselwall/core/storage/app_secure_storage.dart';

/// Remembers that the founder on this device still owes the choice of functions (specs/20
/// "Choosing the functions"): set when H1 has created the household, cleared when the screen
/// is passed. Local to the device and isolated by server and account, like H1's draft, so
/// it is asked on the device that created the family and nowhere else.
abstract class FunctionsChoiceStore {
  Future<bool> isOwed(String server, String userId);
  Future<void> owe(String server, String userId);
  Future<void> clear(String server, String userId);
}

/// In secure storage. A read that fails counts as "not owed": a missing storage must never
/// hold a family on this screen, and the switches stay in the settings.
class SecureFunctionsChoiceStore implements FunctionsChoiceStore {
  SecureFunctionsChoiceStore({FlutterSecureStorage? storage})
    : _storage = storage ?? appSecureStorage;

  final FlutterSecureStorage _storage;
  Future<void> _pending = Future.value();

  String _key(String server, String userId) =>
      'wuselwall.functions-choice.${base64Url.encode(utf8.encode(jsonEncode([server, userId])))}';

  @override
  Future<bool> isOwed(String server, String userId) async {
    await _pending;
    try {
      return await _storage.read(key: _key(server, userId)) == '1';
    } on Object {
      return false;
    }
  }

  @override
  Future<void> owe(String server, String userId) =>
      _enqueue(() => _storage.write(key: _key(server, userId), value: '1'));

  @override
  Future<void> clear(String server, String userId) =>
      _enqueue(() => _storage.delete(key: _key(server, userId)));

  // Ordered, so a slow mark cannot come back after the screen was passed.
  Future<void> _enqueue(Future<void> Function() operation) {
    _pending = _pending.then((_) async {
      try {
        await operation();
      } on Object {
        logError('Saving the functions choice mark failed');
      }
    });
    return _pending;
  }
}

/// For tests and the demo. [owed]: the device that created the family has not passed the
/// screen yet, for any server and account.
class MemoryFunctionsChoiceStore implements FunctionsChoiceStore {
  MemoryFunctionsChoiceStore({bool owed = false}) : _everyone = owed;

  bool _everyone;
  final _owed = <String>{};

  String _key(String server, String userId) => '$server|$userId';

  @override
  Future<bool> isOwed(String server, String userId) async =>
      _everyone || _owed.contains(_key(server, userId));

  @override
  Future<void> owe(String server, String userId) async =>
      _owed.add(_key(server, userId));

  @override
  Future<void> clear(String server, String userId) async {
    _everyone = false;
    _owed.remove(_key(server, userId));
  }
}

final functionsChoiceStoreProvider = Provider<FunctionsChoiceStore>(
  (ref) => SecureFunctionsChoiceStore(),
);
