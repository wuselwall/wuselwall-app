import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/cache/read_cache.dart';
import 'package:wuselwall/core/error/failure.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/realtime/household_channel.dart';
import 'package:wuselwall/features/board/data/board_repository.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';

export 'package:wuselwall/core/time/clock.dart' show clockProvider, nowProvider;

/// What the wall shows: the last good board, when it was fetched, and the failure of
/// the latest attempt if it failed. A wall display that shows yesterday's slightly
/// stale plan is better than one showing an error (specs/09 "Freshness and failure"),
/// so a failure never replaces a board that is already on screen. The last good board
/// is also stored on the device, so a restart without network starts from it.
class BoardSnapshot {
  const BoardSnapshot({this.board, this.fetchedAt, this.failure});

  final WeekBoard? board;
  final DateTime? fetchedAt;
  final Failure? failure;

  /// A board is on screen but the latest refresh failed.
  bool get isStale => board != null && failure != null;
}

/// Topics whose invalidation changes something on the board.
const boardTopics = {
  'board',
  'calendar',
  'school',
  'meals',
  'tasks',
  'shopping',
  'members',
  'settings',
};

/// The kiosk week board. Live through Realtime invalidations, with a full refetch every
/// five minutes as belt and braces and one just after midnight, when "today" moves.
class BoardNotifier extends Notifier<BoardSnapshot> {
  static const refetchEvery = Duration(minutes: 5);

  bool _inFlight = false;
  bool _again = false;
  int _generation = 0;
  String? _household;

  /// What the wall last showed, so a rebuild for the same household (the midnight
  /// one) starts from it instead of a blank wall.
  BoardSnapshot _shown = const BoardSnapshot();

  @override
  BoardSnapshot build() {
    final householdId = ref.watch(
      deviceProvider.select((d) => d.value?.householdId),
    );
    final kept = householdId != null && householdId == _household
        ? _shown
        : const BoardSnapshot();
    _generation++;
    _household = householdId;
    _inFlight = false;
    _again = false;
    _shown = kept;
    if (householdId == null) return kept;
    ref.listen(householdInvalidationsProvider(householdId), (_, next) {
      final topic = next.value?.topic;
      if (topic != null && (topic == '*' || boardTopics.contains(topic))) {
        unawaited(refresh());
      }
    });

    Timer? periodic;
    Timer? daily;
    void startPolling() {
      periodic = Timer.periodic(refetchEvery, (_) => unawaited(refresh()));
      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day + 1, 0, 0, 5);
      daily = Timer(midnight.difference(now), ref.invalidateSelf);
    }

    void stopPolling() {
      periodic?.cancel();
      daily?.cancel();
    }

    startPolling();
    // People can leave the display open behind another route or switch to their
    // own home. Poll only while something watches the board.
    ref.onCancel(stopPolling);
    ref.onResume(startPolling);
    ref.onDispose(stopPolling);

    if (kept.board == null) unawaited(_showStored(_generation));
    Future.microtask(refresh);
    return kept;
  }

  /// The stored board at once, while the first fetch is under way: a wall that restarts
  /// shows its week before the server has answered, or when it never does. The header
  /// says how old it is as soon as that matters (two refetch intervals, or a failure).
  Future<void> _showStored(int generation) async {
    final stored = await ref
        .read(readCacheProvider)
        .peek(
          BoardRepository.weekKey,
          (json) => WeekBoard.fromJson(json! as Map<String, dynamic>),
        );
    if (stored == null || !ref.mounted || generation != _generation) return;
    if (state.board != null) return;
    state = _shown = BoardSnapshot(
      board: stored.value,
      fetchedAt: stored.fetchedAt,
      failure: state.failure,
    );
  }

  /// Fetches the board now. Calls during a fetch coalesce into one more fetch.
  Future<void> refresh() async {
    if (_household == null) return;
    final generation = _generation;
    if (_inFlight) {
      _again = true;
      return;
    }
    _inFlight = true;
    try {
      do {
        _again = false;
        final result = await ref.read(boardRepositoryProvider).week();
        if (!ref.mounted || generation != _generation) return;
        // An answer from the device's store, not from the server: the board of the
        // time it was fetched, shown as the stale board it is.
        final storedAt = ref.read(staleReadsProvider)[BoardRepository.weekKey];
        state = _shown = switch (result) {
          Ok(:final value) when storedAt != null => BoardSnapshot(
            board: value,
            fetchedAt: storedAt,
            failure: const NetworkFailure(),
          ),
          Ok(:final value) => BoardSnapshot(
            board: value,
            fetchedAt: DateTime.now(),
          ),
          Err(:final failure) => BoardSnapshot(
            board: state.board,
            fetchedAt: state.fetchedAt,
            failure: failure,
          ),
        };
      } while (_again);
    } finally {
      if (generation == _generation) _inFlight = false;
    }
  }
}

final boardProvider = NotifierProvider<BoardNotifier, BoardSnapshot>(
  BoardNotifier.new,
);

/// Whether the week board shows every appointment of each day, not only the key ones
/// (FR-8.11: a forgotten key flag must not hide an event from the kitchen). Off by default;
/// the kiosk's idle reverter switches it off again (register_home_page.dart).
class BoardAllEventsNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool on) => state = on;
}

final boardAllEventsProvider = NotifierProvider<BoardAllEventsNotifier, bool>(
  BoardAllEventsNotifier.new,
);

/// Whether the wall looks ahead to next week, by a swipe or its switch (specs/09
/// "Gestures"). The idle reverter brings it back to this week (register_home_page.dart).
class BoardNextWeekNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool on) => state = on;
}

final boardNextWeekProvider = NotifierProvider<BoardNextWeekNotifier, bool>(
  BoardNextWeekNotifier.new,
);

/// The board of the week starting on a Monday, for the look ahead. Fetched while it is
/// shown, without the last-good-snapshot keeping of [boardProvider]: the wall's own
/// week is that one.
final boardWeekProvider = FutureProvider.autoDispose
    .family<WeekBoard, DateTime>((ref, monday) async {
      final result = await ref
          .read(boardRepositoryProvider)
          .week(weekStart: monday);
      return switch (result) {
        Ok(:final value) => value,
        Err(:final failure) => throw failure,
      };
    });
