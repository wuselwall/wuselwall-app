import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/tasks/application/task_actions.dart';
import 'package:wuselwall/features/tasks/application/tasks_providers.dart';
import 'package:wuselwall/features/tasks/domain/tasks_models.dart';
import 'package:wuselwall/features/tasks/ui/task_widgets.dart';
import 'package:wuselwall/features/today/application/today_slots.dart';

/// The acting profile's open chores, due or open today, as a block of the adult Today
/// agenda. Nobody acting has none and fetches nothing.
Future<TodayBlock?> tasksTodayBlock(
  Ref ref,
  DateTime today,
  String? actor,
) async {
  if (actor == null) return null;
  final tasks = [
    for (final t in await ref.watch(tasksTodayProvider.future))
      if (t.assignedProfileId == actor && t.isOpen) t,
  ];
  if (tasks.isEmpty) return null;
  return TodayBlock(
    title: (l10n) => l10n.todayTasksTitle,
    rows: [for (final t in tasks) TodayTaskRow(task: t)],
  );
}

/// What a pull on Today fetches again: today's chores and what the approvals card counts.
Future<void> refreshTasksToday(ProviderContainer container) async {
  container
    ..invalidate(tasksTodayProvider)
    ..invalidate(pendingVerificationsProvider)
    ..invalidate(redemptionsProvider);
}

/// One chore on the adult Today tab, ticked off in place.
class TodayTaskRow extends ConsumerWidget {
  const TodayTaskRow({required this.task, super.key});

  final TaskInstance task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    // Ticked here, the row shows it at once and goes when the agenda refetches; no
    // sound or haptic on a grown-up's screen (specs/26 "Sound and haptics").
    final ticked = isTickShown(ref.watch(pendingTicksProvider), task);
    // A chore that needs a check waits for it once ticked: no strike-through, an
    // hourglass and the words, as on the Aufgaben tab (specs/06 "Verification").
    final waiting = awaitsCheckShown(ticked, task);
    final coin = task.points > 0
        ? PointsCoin(points: task.points, fontSize: 14, withUnit: true)
        : null;
    return ListTile(
      leading: TaskGlyph(iconKey: task.iconKey),
      title: TickedTitle(title: task.title, ticked: ticked && !waiting),
      subtitle: waiting
          ? Wrap(
              spacing: Tokens.space2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [?coin, Text(l10n.tasksWaitingApproval)],
            )
          : coin,
      trailing: TaskTickButton(
        ticked: ticked,
        waiting: waiting,
        onTick: () => unawaited(
          tickTask(context, ProviderScope.containerOf(context), task),
        ),
      ),
    );
  }
}
