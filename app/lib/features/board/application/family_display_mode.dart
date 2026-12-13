import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:wuselwall/core/logging/log.dart';

enum FamilyDisplayMode { today, calendar }

/// Stored for this pairing on this device. A previously paired kitchen wall
/// starts with its week board. A family tablet starts with Today.
typedef FamilyDisplayKey = ({String deviceId, FamilyDisplayMode initial});

class FamilyDisplayModeNotifier extends AsyncNotifier<FamilyDisplayMode> {
  FamilyDisplayModeNotifier(this.device);

  final FamilyDisplayKey device;
  static const _storage = FlutterSecureStorage();
  String get _key => 'family_display_mode:${device.deviceId}';
  Future<void> _pendingWrite = Future.value();

  @override
  Future<FamilyDisplayMode> build() async {
    try {
      final saved = await _storage.read(key: _key);
      return FamilyDisplayMode.values
              .where((mode) => mode.name == saved)
              .firstOrNull ??
          device.initial;
    } on Object catch (error, stack) {
      logError(
        'Reading the family display mode failed',
        error: error,
        stackTrace: stack,
      );
      return device.initial;
    }
  }

  Future<void> select(FamilyDisplayMode mode) async {
    if (state.isLoading) await future;
    if (!ref.mounted || mode == state.value) return;
    state = AsyncData(mode);
    return _pendingWrite = _pendingWrite.then((_) async {
      try {
        await _storage.write(key: _key, value: mode.name);
      } on Object catch (error, stack) {
        logError(
          'Saving the family display mode failed',
          error: error,
          stackTrace: stack,
        );
      }
    });
  }
}

final familyDisplayModeProvider =
    AsyncNotifierProvider.family<
      FamilyDisplayModeNotifier,
      FamilyDisplayMode,
      FamilyDisplayKey
    >(FamilyDisplayModeNotifier.new);
