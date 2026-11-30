import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/reminders/application/reminder_slots.dart';
import 'package:wuselwall/features/school/application/packing_reminder_planner.dart';

/// What this module adds to the `reminders` shell's slots (ADR-024): the evening
/// packing reminder.
final List<Contribution<Object?>> schoolRemindersContributions = [
  reminderPlannerSlot.add(planPackingEvenings),
];
