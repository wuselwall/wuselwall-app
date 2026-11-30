import 'package:wuselwall/features/reminders/domain/reminder_plan.dart';
import 'package:wuselwall/features/tasks/domain/tasks_models.dart';

/// What the chores add to [actor]'s morning summaries: their open chores of each day of
/// [tasks], and the [waiting] approvals.
MorningAddition morningChores({
  required List<TaskInstance> tasks,
  required String actor,
  int waiting = 0,
}) {
  final byDay = <DateTime, int>{};
  for (final t in tasks) {
    if (t.assignedProfileId != actor || !t.isOpen) continue;
    final day = DateTime(t.dueOn.year, t.dueOn.month, t.dueOn.day);
    byDay[day] = (byDay[day] ?? 0) + 1;
  }
  return MorningAddition(choresByDay: byDay, waiting: waiting);
}
