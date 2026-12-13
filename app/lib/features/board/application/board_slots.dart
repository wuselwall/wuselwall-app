import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/board/ui/board_grid.dart';

// The places where modules add to the wall (ADR-024). The wall keeps its layout: it
// sizes the zones and the bars, and the modules draw their part into them and act on
// it. The wall reads these slots with `ref.slot(...)` and names no module; a module
// that is off adds nothing, and the wall shows no zone, strip or footer entry for it.

/// What takes the middle of the header instead of the "als Nächstes" line: the table
/// question during a meal. Null while it has nothing to show; the first that shows
/// something wins.
const boardHeaderMiddleSlot =
    ModuleSlot<Widget? Function(BuildContext context, WidgetRef ref)>(
      'board.header_middle',
    );

/// A zone of the week under the appointments: the warm meal. The wall puts a divider
/// above it and gives it the room the appointments leave, never less than one line of
/// the board's text. Null while it has nothing to show for the frame's week (no meal
/// planned on any day); without any zone, the appointments take that room.
typedef BoardZone = Widget? Function(BoardFrame frame);

const boardZoneSlot = ModuleSlot<BoardZone>('board.zone');

/// Where an entry of the footer stands.
enum BoardFooterPlace {
  /// At the start, at its own width, each followed by a gap: the open chores, Sunday's
  /// look-back.
  start,

  /// Centred in the room the bar has left: the countdowns.
  middle,

  /// At the end, after the night sign, giving way when the line is full: the shopping
  /// list.
  end,
}

/// An entry of the wall's footer (the bar under the week): its place and what it
/// shows, given today's board. Null while it has nothing to show, which leaves no gap
/// either.
typedef BoardFooterEntry = ({
  BoardFooterPlace place,
  Widget? Function(BuildContext context, WidgetRef ref, WeekBoard board) build,
});

const boardFooterSlot = ModuleSlot<BoardFooterEntry>('board.footer');

/// What a tap on a child's name opens: their week as a module shows it (the
/// Stundenplan with the things to bring). Without one, a child's name opens their week
/// like an adult's.
typedef BoardChildWeek = Future<void> Function(
  BuildContext context,
  WeekBoard board,
  String childId,
);

const boardChildWeekSlot = ModuleSlot<BoardChildWeek>('board.child_week');

/// What covers the family display after an idle time: the photos' slideshow. The
/// family display owns the timer, the touch that ends it and the night rule (it never
/// starts at night, nor over a detail or a sheet); the module gives the time and the
/// widget.
typedef BoardIdle = ({
  /// After how many minutes without a touch the cover comes; null for never. Called in
  /// the display's build, so what it watches moves the timer.
  int? Function(WidgetRef ref) minutes,

  /// The cover, filling the screen. It takes no touch: the display ends it. [onEnd] is
  /// for a cover that has nothing more to show; the display then counts from zero.
  Widget Function(BuildContext context, VoidCallback onEnd) build,
});

/// The first that names a time wins.
const boardIdleSlot = ModuleSlot<BoardIdle>('board.idle');
