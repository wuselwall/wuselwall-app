import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/app/theme/night.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/confetti.dart';
import 'package:wuselwall/core/ui/motion.dart';
import 'package:wuselwall/core/ui/snackbars.dart';
import 'package:wuselwall/core/wusel/wusel.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/kid/ui/kid_widgets.dart';
import 'package:wuselwall/features/pocket_money/application/pocket_money_providers.dart';
import 'package:wuselwall/features/pocket_money/data/goal_celebration_store.dart';
import 'package:wuselwall/features/pocket_money/data/pocket_money_repository.dart';
import 'package:wuselwall/features/pocket_money/domain/pocket_money_models.dart';
import 'package:wuselwall/features/pocket_money/ui/money_text.dart';
import 'package:wuselwall/features/pocket_money/ui/money_widgets.dart';
import 'package:wuselwall/features/pocket_money/ui/request_flow.dart';
import 'package:wuselwall/features/today/application/today_providers.dart';
import 'package:wuselwall/features/today/data/notices_repository.dart';
import 'package:wuselwall/features/today/domain/notice.dart';
import 'package:wuselwall/features/wusel/application/celebration.dart';
import 'package:wuselwall/features/wusel/application/wusel_settings.dart';
import 'package:wuselwall/features/wusel/ui/family_wusel.dart';

/// The child's own pocket money on its home (specs/31): the balance and the goal's bar,
/// "Noch CHF 9.50 bis zum Ziel". In the simple view ([large]) the numbers and the goal's
/// picture are larger. A tap opens the account. On the wall, with
/// `pocket_money.on_wall`, only the goal's bar comes, without any amount, and nothing
/// opens. Draws nothing without an account (pocket money off, or no child).
class KidMoneyTile extends ConsumerWidget {
  const KidMoneyTile({required this.member, this.large = false, super.key});

  final Member member;
  final bool large;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(moneyAccountProvider(member.id));
    if (account == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final goal = account.goal;
    if (account.wallOnly) {
      if (goal == null) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: Tokens.space4),
        child: KidCard(
          key: const ValueKey('kid-money-wall'),
          child: GoalBar(goal: goal, large: large),
        ),
      );
    }
    final currency = account.currency ?? 'EUR';
    // A goal the balance reached for the first time: the child's home cheers once.
    if (goal?.reachedAt != null &&
        ref.read(actingProfileProvider) == member.id) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          unawaited(celebrateGoalOnce(context, ref, account: account));
        }
      });
    }
    final request = account.request;
    return Padding(
      padding: const EdgeInsets.only(top: Tokens.space4),
      child: KidCard(
        key: const ValueKey('kid-money-tile'),
        onTap: () =>
            unawaited(context.push(Routes.pocketMoneyChild(member.id))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.savings_rounded,
                  size: large ? 44 : 36,
                  color: context.ww.points,
                ),
                const SizedBox(width: Tokens.space3),
                // The label and the balance share the line while both fit; otherwise
                // the balance goes under the label, and no word is broken.
                Expanded(
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: Tokens.space2,
                    children: [
                      Text(
                        l10n.pocketMoneyMine,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      MoneyAmount(
                        key: const ValueKey('kid-money-balance'),
                        minor: account.balance,
                        currency: currency,
                        style:
                            (large
                                    ? theme.textTheme.headlineMedium
                                    : theme.textTheme.headlineSmall)
                                ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (goal != null) ...[
              const SizedBox(height: Tokens.space3),
              GoalBar(goal: goal, currency: currency, large: large),
            ],
            if (request != null) ...[
              const SizedBox(height: Tokens.space2),
              SpokenMoneyText(
                (money) =>
                    l10n.pocketMoneyAskWaiting(money(request.amountMinor)),
                currency: currency,
                style: theme.textTheme.bodyLarge,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Celebrates [account]'s goal once on this device, when the balance has reached it
/// (specs/26: one celebration per moment, and not at night), then offers to ask for the
/// payout. Only on the child's own home.
Future<void> celebrateGoalOnce(
  BuildContext context,
  WidgetRef ref, {
  required MoneyAccount account,
}) async {
  final goal = account.goal;
  final id = goal?.id;
  if (goal == null || id == null || goal.reachedAt == null) return;
  if (ref.read(actingProfileProvider) != account.profileId) return;
  // At night the moment waits for the morning: it is not claimed.
  if (ref.read(nightProvider)) return;
  if (!await ref.read(goalCelebrationStoreProvider).claim(id)) return;
  if (!context.mounted) return;
  if (!ref.read(celebrationProvider).claimMoment('goal-reached/$id')) return;
  final motion = motionAllowed(context);
  final ask = await showGeneralDialog<bool>(
    context: context,
    barrierLabel: goal.title,
    transitionDuration: motion ? Tokens.motionStandard : Duration.zero,
    pageBuilder: (_, _, _) => GoalCelebration(goal: goal),
    transitionBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );
  if (ask != true || !context.mounted) return;
  // The account as it is now: the balance may have moved meanwhile.
  final now = ref.read(moneyAccountProvider(account.profileId)) ?? account;
  if (now.request != null) return;
  await askForPayout(context, ref, account: now, amount: goal.priceMinor);
}

/// The moment the balance reaches the goal: confetti in the family's colours, Wusel
/// cheering, the badge sound, and the offer to ask for the payout.
class GoalCelebration extends ConsumerStatefulWidget {
  const GoalCelebration({required this.goal, super.key});

  final SavingsGoal goal;

  @override
  ConsumerState<GoalCelebration> createState() => _GoalCelebrationState();
}

class _GoalCelebrationState extends ConsumerState<GoalCelebration> {
  @override
  void initState() {
    super.initState();
    // The sound and the haptic follow the device's, the member's and the night's rules.
    unawaited(ref.read(celebrationProvider).cue(Cue.badge));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ww = context.ww;
    final theme = Theme.of(context);
    final motion = motionAllowed(context);
    return Material(
      key: const ValueKey('money-goal-celebration'),
      color: theme.colorScheme.surface,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (motion)
            IgnorePointer(
              child: ConfettiBurst(
                colors: [
                  for (final c in ref.watch(wuselTuftsProvider))
                    ww.member(c).ink,
                  ww.points,
                ],
              ),
            ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(Tokens.space6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const FamilyWusel(
                      pose: WuselPose.cheer,
                      size: 160,
                      quietAllowed: true,
                    ),
                    const SizedBox(height: Tokens.space3),
                    GoalPicture(iconKey: widget.goal.iconKey, size: 72),
                    const SizedBox(height: Tokens.space3),
                    Text(
                      l10n.pocketMoneyGoalCheer(widget.goal.title),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: Tokens.space6),
                    FilledButton.icon(
                      key: const ValueKey('money-goal-celebration-ask'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(240, 56),
                      ),
                      onPressed: () => Navigator.of(context).pop(true),
                      icon: const Icon(Icons.payments_outlined),
                      label: Text(l10n.pocketMoneyAskPayout),
                    ),
                    const SizedBox(height: Tokens.space2),
                    TextButton(
                      key: const ValueKey('money-goal-celebration-later'),
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text(l10n.pocketMoneyLater),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A parent's answer to the child's request, on the child's home (the notice
/// `money_decided`): "Mama hat CHF 12 ausgezahlt", or her reason for a no. "Gesehen"
/// puts it away.
class KidMoneyDecisionCard extends ConsumerWidget {
  const KidMoneyDecisionCard({required this.actor, super.key});

  final String actor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(pocketMoneyOnProvider)) return const SizedBox.shrink();
    final notices = ref.watch(noticesProvider).value ?? const <AppNotice>[];
    final notice = notices
        .where((n) => n.kind == NoticeKind.moneyDecided)
        .firstOrNull;
    final decision = notice == null
        ? null
        : MoneyDecision.fromData(notice.data);
    if (notice == null || decision == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Tokens.space3),
      child: KidCard(
        key: const ValueKey('kid-money-decision'),
        child: Row(
          children: [
            Icon(
              decision.approved
                  ? Icons.check_circle_rounded
                  : Icons.chat_bubble_outline_rounded,
              size: 36,
              color: decision.approved
                  ? context.ww.success
                  : theme.colorScheme.primary,
            ),
            const SizedBox(width: Tokens.space3),
            Expanded(
              child: SpokenMoneyText(
                (money) =>
                    decisionWords(context, notice.name, decision, money: money),
                currency: decision.currency,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton(
              key: const ValueKey('kid-money-decision-seen'),
              onPressed: () async {
                final result = await ref
                    .read(noticesRepositoryProvider)
                    .dismiss(actor: actor, key: notice.key);
                ref.invalidate(noticesProvider);
                if (!context.mounted) return;
                if (result case Err(:final failure)) {
                  context.showFailure(failure);
                }
              },
              child: Text(l10n.todayNoticeDismiss),
            ),
          ],
        ),
      ),
    );
  }
}

/// A decision in one sentence for the child: who decided and, for a no, why.
String decisionWords(
  BuildContext context,
  String guardian,
  MoneyDecision decision, {
  String Function(int minor)? money,
}) {
  final l10n = context.l10n;
  final amount =
      money?.call(decision.amountMinor) ??
      context.money(decision.amountMinor, decision.currency);
  return decision.approved
      ? l10n.pocketMoneyDecidedYes(guardian, amount)
      : l10n.pocketMoneyDecidedNo(guardian, amount, decision.reason ?? '');
}
