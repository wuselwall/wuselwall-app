import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/board/application/board_slots.dart';
import 'package:wuselwall/features/tasks/ui/board_open_tasks.dart';

/// What Ämtli adds to the wall (ADR-024): today's open chores at the start of the
/// footer, which open the family's chore board.
final List<Contribution<Object?>> tasksBoardContributions = [
  boardFooterSlot.add((
    place: BoardFooterPlace.start,
    build: (context, ref, board) => BoardOpenTasksTile(board: board),
  ), order: 10),
];
