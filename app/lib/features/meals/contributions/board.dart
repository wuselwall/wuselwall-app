import 'package:flutter/widgets.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/board/application/board_slots.dart';
import 'package:wuselwall/features/board/ui/board_grid.dart';
import 'package:wuselwall/features/meals/ui/board_meal_row.dart';

/// What the meal plan adds to the wall (ADR-024, specs/07): the zone "Warmes Essen"
/// under the appointments, which opens the week's meals with who is eating. A week
/// without a planned meal has no such zone: seven times "nothing planned" says nothing.
final List<Contribution<Object?>> mealsBoardContributions = [
  boardZoneSlot.add(_mealZone),
];

Widget? _mealZone(BoardFrame frame) =>
    frame.board.days.any((day) => day.meals.any((meal) => meal.isPlanned))
    ? MealRow(frame: frame)
    : null;
