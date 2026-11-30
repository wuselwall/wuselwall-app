import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/text/search.dart';
import 'package:wuselwall/core/ui/search_field.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/search/application/search_slots.dart';
import 'package:wuselwall/features/tasks/application/task_defaults.dart';
import 'package:wuselwall/features/tasks/application/tasks_providers.dart';
import 'package:wuselwall/features/tasks/domain/tasks_models.dart';
import 'package:wuselwall/features/tasks/ui/task_editor.dart';
import 'package:wuselwall/features/tasks/ui/task_widgets.dart';
import 'package:wuselwall/features/tasks/ui/tasks_rewards_tab.dart';

/// The chores and rewards in the search (FR-10.3): one section, the chores first. A tap
/// opens the editor, as in the chores and rewards lists.
final SearchSource tasksSearchSource = SearchSource(
  id: 'tasks',
  title: (l10n) => l10n.searchSectionTasks,
  find: (ref, query) => [
    for (final d in searchIn(
      query,
      ref.watch(taskDefinitionsProvider).value ?? const <TaskDefinition>[],
      (d) => [d.title],
    ))
      _ChoreTile(definition: d),
    for (final r in searchIn(
      query,
      ref.watch(rewardsProvider).value ?? const <Reward>[],
      (r) => [r.title],
    ))
      _RewardTile(reward: r),
  ],
);

class _ChoreTile extends ConsumerWidget {
  const _ChoreTile({required this.definition});

  final TaskDefinition definition;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
    key: ValueKey('search-chore-${definition.id}'),
    leading: SearchLeading(child: TaskGlyph(iconKey: definition.iconKey)),
    title: Text(definition.title),
    subtitle: Text(context.l10n.searchKindChore),
    onTap: () async {
      final members = ref.read(membersProvider).value ?? const <Member>[];
      final defaults = await ref.read(taskDefaultsProvider.future);
      if (!context.mounted) return;
      await showTaskEditor(
        context,
        members: members,
        defaults: defaults,
        existing: definition,
      );
    },
  );
}

class _RewardTile extends ConsumerWidget {
  const _RewardTile({required this.reward});

  final Reward reward;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
    key: ValueKey('search-reward-${reward.id}'),
    leading: const SearchLeading(child: Icon(Icons.card_giftcard_outlined)),
    title: Text(reward.title),
    subtitle: Text(context.l10n.searchKindReward),
    onTap: () => openRewardEditor(context, ref, existing: reward),
  );
}
