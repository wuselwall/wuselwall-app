import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:wuselwall/core/logging/log.dart';

/// Whether this device has celebrated a reached savings goal: the child's home cheers
/// once per goal (specs/31, specs/26 "The budget is one celebration per moment"), not on
/// every open, and not again after a restart.
abstract class GoalCelebrationStore {
  /// True when the goal [goalId] has not been celebrated on this device yet, and from
  /// now on counts as celebrated.
  Future<bool> claim(String goalId);
}

/// The claims of this app run only: the tests and the demo.
class MemoryGoalCelebrationStore implements GoalCelebrationStore {
  final _claimed = <String>{};

  @override
  Future<bool> claim(String goalId) async => _claimed.add(goalId);
}

/// Kept on the device with the app's other small preferences. Only the newest
/// [_keep] goals are remembered: a child reaches a handful a year.
class SecureGoalCelebrationStore implements GoalCelebrationStore {
  SecureGoalCelebrationStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'wuselwall.pocket_money.goals_celebrated';
  static const _keep = 50;

  final FlutterSecureStorage _storage;

  /// Claims of this run, so a second open does not wait for the storage.
  final _memory = MemoryGoalCelebrationStore();

  @override
  Future<bool> claim(String goalId) async {
    if (!await _memory.claim(goalId)) return false;
    try {
      final stored = (await _storage.read(key: _key))?.split(',') ?? const [];
      if (stored.contains(goalId)) return false;
      final kept = [...stored, goalId];
      await _storage.write(
        key: _key,
        value: kept
            .skip(kept.length > _keep ? kept.length - _keep : 0)
            .join(','),
      );
    } on Object catch (error, stack) {
      // Without the storage the celebration still comes once in this run.
      logError(
        'Saving the goal celebration failed',
        error: error,
        stackTrace: stack,
      );
    }
    return true;
  }
}

/// Under `flutter test` the secure storage has no platform.
bool get _underTest =>
    !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

final goalCelebrationStoreProvider = Provider<GoalCelebrationStore>(
  (ref) =>
      _underTest ? MemoryGoalCelebrationStore() : SecureGoalCelebrationStore(),
);
