import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/board/application/board_slots.dart';
import 'package:wuselwall/features/meals/ui/board_meal_row.dart';

/// What the meal plan adds to the wall (ADR-024, specs/07): the zone "Warmes Essen"
/// under the appointments, which opens the week's meals with who is eating.
final List<Contribution<Object?>> mealsBoardContributions = [
  boardZoneSlot.add((frame) => MealRow(frame: frame)),
];
