import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/pocket_money/application/allowance_reminder_planner.dart';
import 'package:wuselwall/features/reminders/application/reminder_slots.dart';

/// What pocket money adds to the `reminders` shell's slots (ADR-024): the morning of a
/// child's allowance day on its own phone.
final List<Contribution<Object?>> pocketMoneyRemindersContributions = [
  reminderPlannerSlot.add(planAllowanceDays),
];
