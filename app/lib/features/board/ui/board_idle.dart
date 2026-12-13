import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/theme/night.dart';
import 'package:wuselwall/features/board/application/board_slots.dart';

/// How the family display counts its idle time. A test passes a short [minute]; the
/// demo starts with the cover up ([startCovered]) for a screenshot.
@immutable
class BoardIdleTiming {
  const BoardIdleTiming({
    this.minute = const Duration(minutes: 1),
    this.startCovered = false,
  });

  /// How long one of the minutes of [BoardIdle.minutes] lasts.
  final Duration minute;

  /// The cover is up from the first frame, as after an idle time.
  final bool startCovered;
}

final boardIdleTimingProvider = Provider<BoardIdleTiming>(
  (ref) => const BoardIdleTiming(),
);

/// The family display's idle time ([boardIdleSlot]): after the minutes a module names
/// without any touch, the module's cover lies over [child]. Any touch ends it and is
/// not passed on to what lies underneath. It does not start while [active] is false (a
/// detail, a sheet or a dialog is open above the display) or during the night hours,
/// and it ends when the night begins.
class BoardIdleHost extends ConsumerStatefulWidget {
  const BoardIdleHost({required this.active, required this.child, super.key});

  /// The display is the screen's top route.
  final bool active;
  final Widget child;

  @override
  ConsumerState<BoardIdleHost> createState() => _BoardIdleHostState();
}

class _BoardIdleHostState extends ConsumerState<BoardIdleHost> {
  Timer? _timer;
  bool _covered = false;

  /// What the running timer was set for: (may start, minutes, one minute's length).
  (bool, int?, Duration)? _armedFor;
  bool _first = true;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Counts from zero: the cover comes after [minutes], unless it may not.
  void _arm({required bool allowed, required int? minutes, Duration? minute}) {
    _timer?.cancel();
    _timer = null;
    if (!allowed || minutes == null || _covered) return;
    _timer = Timer((minute ?? const Duration(minutes: 1)) * minutes, () {
      if (mounted) setState(() => _covered = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final timing = ref.watch(boardIdleTimingProvider);
    final night = ref.watch(nightProvider);
    BoardIdle? idle;
    int? minutes;
    for (final entry in ref.slot(boardIdleSlot)) {
      final wanted = entry.minutes(ref);
      if (wanted != null && wanted > 0) {
        idle = entry;
        minutes = wanted;
        break;
      }
    }
    final allowed = widget.active && !night && idle != null;
    // The module learns its minutes once its source has loaded, so "from the first
    // frame" means the first build in which the cover may come.
    if (_first && allowed) {
      _first = false;
      _covered = timing.startCovered;
    }
    // The cover ends when the night begins, something opens above the display, or the
    // module no longer wants it.
    if (!allowed) _covered = false;
    final wantedFor = (allowed, minutes, timing.minute);
    if (wantedFor != _armedFor) {
      _armedFor = wantedFor;
      _arm(allowed: allowed, minutes: minutes, minute: timing.minute);
    }

    void restart() =>
        _arm(allowed: allowed, minutes: minutes, minute: timing.minute);

    void end() {
      if (!_covered) return;
      setState(() => _covered = false);
      restart();
    }

    void touched() => _covered ? end() : restart();

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => touched(),
      onPointerMove: (_) {
        if (!_covered) restart();
      },
      onPointerHover: (_) {
        if (!_covered) restart();
      },
      onPointerSignal: (_) => touched(),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          // Under the cover nothing is read out or focused.
          ExcludeSemantics(
            excluding: _covered,
            child: ExcludeFocus(excluding: _covered, child: widget.child),
          ),
          if (_covered && idle != null)
            Positioned.fill(
              // Opaque: the touch that ends the cover never reaches the week.
              child: AbsorbPointer(
                key: const ValueKey('board-idle-cover'),
                child: idle.build(context, end),
              ),
            ),
        ],
      ),
    );
  }
}
