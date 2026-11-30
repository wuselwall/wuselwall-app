import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/reminders/application/reminder_slots.dart';
import 'package:wuselwall/features/tasks/application/task_reminder_planner.dart';

/// What this module adds to the `reminders` shell's slots (ADR-024): the open chores of
/// the day and the approvals in the morning summary.
final List<Contribution<Object?>> tasksRemindersContributions = [
  reminderMorningSlot.add(planChoreMornings),
];
