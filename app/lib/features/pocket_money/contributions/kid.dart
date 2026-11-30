import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/kid/application/kid_slots.dart';
import 'package:wuselwall/features/pocket_money/ui/kid_money.dart';

/// What pocket money adds to the `kid` shell's slots (ADR-024, specs/31). The tile with
/// the balance and the goal comes after the day's own things, never above the chores or
/// school: on "Mein Tag" last after the meal and the wish, in the simple view at the end,
/// after the shopping list, today only. A parent's answer to a request is news, under
/// the greeting after the badge and the family's moments. With pocket money off none of
/// these is there, and nothing else moves.
final List<Contribution<Object?>> pocketMoneyKidContributions = [
  kidUnderGreetingSlot.add(
    (context, ref, day) => [
      if (day.isToday) KidMoneyDecisionCard(actor: day.actor),
    ],
    order: 30,
  ),
  kidAfterMealSlot.add(
    (context, ref, day) => [if (!day.simple) KidMoneyTile(member: day.member)],
    order: 100,
  ),
  kidSimpleEndSlot.add(
    (context, ref, day) => [
      if (day.isToday) KidMoneyTile(member: day.member, large: true),
    ],
    order: 100,
  ),
];
