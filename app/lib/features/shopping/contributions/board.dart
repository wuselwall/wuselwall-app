import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/board/application/board_slots.dart';
import 'package:wuselwall/features/shopping/ui/wall_shopping.dart';

/// What the shopping list adds to the wall (ADR-024): its count at the end of the
/// footer, which opens the list.
final List<Contribution<Object?>> shoppingBoardContributions = [
  boardFooterSlot.add((
    place: BoardFooterPlace.end,
    build: (context, ref, board) => BoardShoppingTile(board: board),
  ), order: 40),
];
