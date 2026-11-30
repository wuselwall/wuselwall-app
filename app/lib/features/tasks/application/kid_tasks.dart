import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/realtime/household_channel.dart';
import 'package:wuselwall/core/time/clock.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/tasks/data/kid_badges_repository.dart';
import 'package:wuselwall/features/tasks/domain/tasks_models.dart';

/// The rules of the chores, points and badges in the kid register, kept apart from the
/// widgets so they can be read and tested without a tree. Nothing here compares
/// children with each other.

/// The chores a child sees: their own and the ones open for anyone. Open ones first,
/// then the ticked ones, so the child sees what is left.
List<TaskInstance> kidMyTasks(List<TaskInstance> all, String actor) {
  final mine = [
    for (final t in all)
      if (t.assignedProfileId == actor || t.assignedProfileId == null) t,
  ];
  return [...mine.where((t) => !t.isTicked), ...mine.where((t) => t.isTicked)];
}

/// The acting child's balance. Other members' balances never leave this function.
int kidBalanceOf(Map<String, int> balances, String actor) =>
    balances[actor] ?? 0;

/// What a reward card shows for the acting child.
enum KidRewardState {
  /// Not affordable yet: encouraging, with the missing points.
  needMore,

  /// Asked for and waiting for a guardian.
  waiting,
  soldOut,

  /// Affordable and free to ask for.
  ready,
}

KidRewardState kidRewardState({
  required int costPoints,
  required int balance,
  required bool waiting,
  required bool soldOut,
}) {
  if (waiting) return KidRewardState.waiting;
  if (soldOut) return KidRewardState.soldOut;
  if (balance < costPoints) return KidRewardState.needMore;
  return KidRewardState.ready;
}

/// Points still missing for a reward, never negative.
int kidPointsMissing(int costPoints, int balance) =>
    (costPoints - balance).clamp(0, costPoints);

/// Earned badges first, then the rest, at most [max] in all.
List<KidBadge> kidBadgeRow(List<KidBadge> badges, {int max = 8}) {
  final sorted = [...badges]
    ..sort((a, b) => (b.earned ? 1 : 0).compareTo(a.earned ? 1 : 0));
  return sorted.take(max).toList();
}

/// The streaks of the acting child that are running, with their chore's title. A streak
/// whose chore is no longer active is left out.
List<({int days, String title})> kidStreakRows({
  required List<Streak> streaks,
  required List<TaskDefinition> definitions,
  required String actor,
}) {
  final titles = {for (final d in definitions) d.id: d.title};
  return [
    for (final s in streaks)
      if (s.profileId == actor &&
          s.currentLength > 0 &&
          titles[s.definitionId] != null)
        (days: s.currentLength, title: titles[s.definitionId]!),
  ]..sort((a, b) => b.days.compareTo(a.days));
}

/// The redemptions of [actor] that were waiting in [before] and that a grown-up has
/// since approved or handed over in [after]: a yes that arrived from another device.
List<String> kidNewlyApproved(
  List<RewardRedemption> before,
  List<RewardRedemption> after,
  String actor,
) {
  final waiting = {
    for (final r in before)
      if (r.profileId == actor && r.status == RedemptionStatus.requested) r.id,
  };
  return [
    for (final r in after)
      if (waiting.contains(r.id) &&
          (r.status == RedemptionStatus.approved ||
              r.status == RedemptionStatus.fulfilled))
        r.id,
  ];
}

/// A child's badges (earned and unearned). Refetched on the `tasks` topic, with the
/// rest of the chores.
final kidBadgesProvider = FutureProvider.autoDispose
    .family<List<KidBadge>, String>((ref, profileId) async {
      ref.watch(deviceKeyProvider);
      final householdId = ref.watch(deviceProvider).value?.householdId;
      if (householdId != null) {
        refreshOnInvalidation(ref, householdId: householdId, topic: 'tasks');
      }
      return (await ref.watch(kidBadgesRepositoryProvider).badges(profileId))
          .unwrap();
    });

/// The child's badge earned in the last two days, newest first; null for none. A badge
/// usually arrives with the nightly job, so "new" lasts long enough to be seen the next
/// day (specs/25: Wusel is proud of it).
final kidNewBadgeProvider = Provider.autoDispose.family<KidBadge?, String>((
  ref,
  profileId,
) {
  final now = ref.watch(
    nowProvider.select((n) => DateTime(n.year, n.month, n.day)),
  );
  final since = DateTime(now.year, now.month, now.day - 1);
  final fresh = [
    for (final b
        in ref.watch(kidBadgesProvider(profileId)).value ?? const <KidBadge>[])
      if (b.earned && b.awardedAt != null && !b.awardedAt!.isBefore(since)) b,
  ]..sort((a, b) => b.awardedAt!.compareTo(a.awardedAt!));
  return fresh.firstOrNull;
});
