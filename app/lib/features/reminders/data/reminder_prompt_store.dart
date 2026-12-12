import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:wuselwall/core/logging/log.dart';

/// What this phone remembers about asking for notifications. Per device, so a phone
/// that was never asked is not counted as asked because another one was.
abstract class ReminderPromptStore {
  /// The getting-started row "Erinnerungen einschalten" was dismissed ("Brauchen wir
  /// nicht"): the phone is not offered them again by itself.
  Future<bool> dismissed();

  Future<void> dismiss();

  /// The system was asked and said no. Neither system asks a second time by itself, so
  /// from then on the way leads through the system settings.
  Future<bool> refused();

  Future<void> markRefused();

  /// The sheet of the arrival at home ("Darf WuselWall dich erinnern?") was shown.
  Future<bool> offered();

  Future<void> markOffered();
}

class SecureReminderPromptStore implements ReminderPromptStore {
  SecureReminderPromptStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _dismissedKey = 'wuselwall.reminders.card_dismissed';
  static const _refusedKey = 'wuselwall.reminders.refused';
  static const _offeredKey = 'wuselwall.reminders.offered';

  final FlutterSecureStorage _storage;

  @override
  Future<bool> dismissed() => _read(_dismissedKey);

  @override
  Future<void> dismiss() => _mark(_dismissedKey);

  @override
  Future<bool> refused() => _read(_refusedKey);

  @override
  Future<void> markRefused() => _mark(_refusedKey);

  @override
  Future<bool> offered() => _read(_offeredKey);

  @override
  Future<void> markOffered() => _mark(_offeredKey);

  Future<bool> _read(String key) async {
    try {
      return (await _storage.read(key: key)) == 'true';
    } on Object catch (error, stack) {
      logError(
        'Reading the reminder prompt state failed',
        error: error,
        stackTrace: stack,
      );
      return false;
    }
  }

  Future<void> _mark(String key) async {
    try {
      await _storage.write(key: key, value: 'true');
    } on Object catch (error, stack) {
      logError(
        'Saving the reminder prompt state failed',
        error: error,
        stackTrace: stack,
      );
    }
  }
}

final reminderPromptStoreProvider = Provider<ReminderPromptStore>(
  (ref) => SecureReminderPromptStore(),
);

/// The same in memory: the demo and the tests, where no secure storage exists.
class MemoryReminderPromptStore implements ReminderPromptStore {
  MemoryReminderPromptStore({
    this.isDismissed = false,
    this.isRefused = false,
    this.isOffered = false,
  });

  bool isDismissed;
  bool isRefused;
  bool isOffered;

  @override
  Future<bool> dismissed() async => isDismissed;

  @override
  Future<void> dismiss() async => isDismissed = true;

  @override
  Future<bool> refused() async => isRefused;

  @override
  Future<void> markRefused() async => isRefused = true;

  @override
  Future<bool> offered() async => isOffered;

  @override
  Future<void> markOffered() async => isOffered = true;
}
