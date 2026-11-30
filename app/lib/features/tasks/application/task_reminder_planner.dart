import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/logging/log.dart';
import 'package:wuselwall/core/realtime/household_channel.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/reminders/application/reminder_slots.dart';
import 'package:wuselwall/features/reminders/domain/reminder_plan.dart';
import 'package:wuselwall/features/tasks/data/tasks_repository.dart';
import 'package:wuselwall/features/tasks/domain/task_reminders.dart';
import 'package:wuselwall/features/tasks/domain/tasks_models.dart';

/// The chores in the morning summary: the person's open chores of each day of the plan,
/// and, for a guardian whose summary is on, what waits for approval. A changed chore
/// plans again.
Future<MorningAddition> planChoreMornings(
  Ref ref,
  ReminderRequest request,
) async {
  refreshOnInvalidation(ref, householdId: request.householdId, topic: 'tasks');
  final repository = ref.watch(tasksRepositoryProvider);
  final today = request.today;
  final tasks = <TaskInstance>[];
  for (var i = 0; i < planDays; i++) {
    final day = DateTime(today.year, today.month, today.day + i);
    tasks.addAll((await repository.instancesOn(day)).unwrap());
  }
  return morningChores(
    tasks: tasks,
    actor: request.actor,
    waiting: request.morning ? await _approvals(ref, request.actor) : 0,
  );
}

/// What waits for [actor] as a guardian, for the next morning summary: chores to check
/// and reward requests as the app sees them now (no push, specs/16 step 10.5). Zero for
/// anyone else, and zero rather than no reminders when the lists cannot be loaded.
Future<int> _approvals(Ref ref, String actor) async {
  final members = await ref.watch(membersProvider.future);
  if (!members.any((m) => m.id == actor && m.isGuardian)) return 0;
  final repository = ref.watch(tasksRepositoryProvider);
  try {
    return PendingApprovals.of(
      checks: (await repository.pendingVerifications()).unwrap(),
      redemptions: (await repository.redemptions()).unwrap(),
    ).total;
  } on Object catch (error, stack) {
    logError(
      'Approvals left out of the morning summary',
      error: error,
      stackTrace: stack,
    );
    return 0;
  }
}
