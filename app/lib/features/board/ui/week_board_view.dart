import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/theme/night.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/ui/swipe_stepper.dart';
import 'package:wuselwall/features/birthdays/application/birthday_providers.dart';
import 'package:wuselwall/features/board/application/board_providers.dart';
import 'package:wuselwall/features/board/application/board_slots.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/board/ui/board_footer.dart';
import 'package:wuselwall/features/board/ui/board_geometry.dart';
import 'package:wuselwall/features/board/ui/board_grid.dart';
import 'package:wuselwall/features/board/ui/board_header.dart';
import 'package:wuselwall/features/board/ui/board_presence.dart';
import 'package:wuselwall/features/board/ui/board_zones.dart';
import 'package:wuselwall/features/board/ui/kiosk_canvas.dart';

/// The kiosk week board, drawn at canvas size (wrap it in [KioskCanvas]).
///
/// Seven day columns; every column has the same zones in the same order at the same
/// height, so the eye reads by position (specs/09 "The rule that makes it readable").
/// The fixed bands are the header (with the next-up line), the day names, the dividers
/// between the zones and the footer (absent while it has nothing to show, see
/// [BoardFooter]); the zones share the rest and never scroll. The
/// zones under the appointments come from the modules ([boardZoneSlot]: the warm meal);
/// without one, the appointments take their room.
/// There is no narrow-screen variant: the canvas is never narrower than
/// [KioskCanvas.designWidth]; a wider panel widens the day columns.
///
/// Looking ahead (specs/09 "Gestures"), [week] is next week's board: it fills the day
/// columns, while the header and the footer stay with today's [snapshot]. While it
/// loads or fails, [placeholder] stands where the columns go. A swipe
/// ([onPreviousWeek], [onNextWeek]) moves the columns only: the header and the footer
/// belong to today and stay where they are.
class WeekBoardView extends ConsumerWidget {
  const WeekBoardView({
    required this.snapshot,
    this.week,
    this.placeholder,
    this.onShowToday,
    this.onPreviousWeek,
    this.onNextWeek,
    super.key,
  });

  final BoardSnapshot snapshot;
  final WeekBoard? week;
  final Widget? placeholder;
  final VoidCallback? onShowToday;
  final VoidCallback? onPreviousWeek;
  final VoidCallback? onNextWeek;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = snapshot.board;
    if (today == null) return const SizedBox.shrink();

    final night = ref.watch(nightProvider);
    // The zones the modules put under the appointments (the warm meal).
    BoardFrame frameOf(WeekBoard board) => BoardFrame(
      board: board,
      geometry: BoardGeometry(
        // The canvas's own width: KioskCanvas reports it as the screen's.
        canvasWidth: math.max(
          KioskCanvas.designWidth,
          MediaQuery.sizeOf(context).width,
        ),
        todayIndex: board.todayIndex,
      ),
      night: night,
    );
    final board = week ?? today;
    final frame = frameOf(board);
    final geometry = frame.geometry;
    // The zones the modules put under the appointments (the warm meal), each only
    // while it has something to show for this week.
    final zones = [for (final zone in ref.slot(boardZoneSlot)) ?zone(frame)];
    final ww = context.ww;
    final scheme = Theme.of(context).colorScheme;
    // A birthday this week takes the day names' second line, as a holiday does.
    final headerHeight = DayHeaderRow.heightOf(
      board,
      birthdays: ref
          .watch(weekBirthdaysProvider(board.days.first.date))
          .any((d) => d.isNotEmpty),
    );
    // Past days and, at night, every day but today and tomorrow recede through their
    // ground colour rather than through opacity on their own text (A6/A7,
    // `t_da411148`): the text keeps its full, contrast-checked colour in every shade.
    final grounds = [
      for (var i = 0; i < BoardGeometry.dayCount; i++)
        frame.recede(i)
            ? ww.sunken
            : frame.isToday(i)
            ? scheme.surfaceContainerLow
            : null,
    ];

    return ColoredBox(
      color: scheme.surface,
      child: Column(
        children: [
          BoardHeader(
            frame: week == null ? frame : frameOf(today),
            snapshot: snapshot,
            onShowToday: onShowToday,
          ),
          if (snapshot.isStale) const BoardOfflineBanner(),
          Expanded(
            child: _swiped(
              placeholder ??
                  Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: GroundPainter(geometry, grounds),
                        ),
                      ),
                      // Under the zones: a bar that runs across today covers the border.
                      if (frame.todayIndex != null)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: TodayBorderPainter(
                                geometry,
                                scheme.primary,
                              ),
                            ),
                          ),
                        ),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final scaler = MediaQuery.textScalerOf(context);
                          // One line of the board's 24 px text at the reader's text
                          // size. Up to 200 % the bands' own heights hold it; above
                          // that (iOS goes to 312 %) a band grows to its line rather
                          // than cut it or overflow (specs/09: respect the system text
                          // size, never clamp it). A canvas taller than the 800 px
                          // reference has the room; the meal zone gives it up first.
                          final line = (scaler.scale(24) * 1.15).ceilToDouble();
                          final dayHeight = math.max(headerHeight, line);
                          final memberHeight = math.max(56.0, line);
                          // A zone under the appointments keeps at least one line.
                          final zoneFloor = math.max(
                            56,
                            scaler.scale(24) * 1.1 + 10,
                          );
                          final reserved =
                              dayHeight +
                              memberHeight * board.members.length +
                              math.max(56, scaler.scale(24) * 1.15 + 12) +
                              (1 + zones.length) * BoardDivider.height +
                              zones.length * zoneFloor;
                          // Reduce appointment summaries before squeezing any action or
                          // meal below its floor. The zone and all seven days remain.
                          // Its full form is a line for each of the three day parts.
                          final fullAppointments = math.max(168.0, 3 * line);
                          final appointmentHeight =
                              constraints.maxHeight - reserved >=
                                  fullAppointments
                              ? fullAppointments
                              : math.max(56.0, line);
                          final appointments = TermineRows(frame: frame);
                          return Column(
                            children: [
                              SizedBox(
                                height: dayHeight,
                                child: DayHeaderRow(frame: frame),
                              ),
                              const BoardDivider(),
                              // Compact containing row actions have a real 56px floor.
                              SizedBox(
                                height: memberHeight * board.members.length,
                                child: PresenceRows(frame: frame),
                              ),
                              const BoardDivider(),
                              // Without a zone under them, the appointments take the
                              // room that is left.
                              if (zones.isEmpty)
                                Expanded(child: appointments)
                              else
                                SizedBox(
                                  height: appointmentHeight,
                                  child: appointments,
                                ),
                              for (final zone in zones) ...[
                                const BoardDivider(),
                                Expanded(flex: 8, child: zone),
                              ],
                            ],
                          );
                        },
                      ),
                    ],
                  ),
            ),
          ),
          BoardFooter(board: today, night: night),
        ],
      ),
    );
  }

  /// [columns] following a swipe to the other week, when the board steps at all.
  Widget _swiped(Widget columns) => onPreviousWeek == null && onNextWeek == null
      ? columns
      : SwipeStepper(
          onPrevious: onPreviousWeek,
          onNext: onNextWeek,
          child: columns,
        );
}
