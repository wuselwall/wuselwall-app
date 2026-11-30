import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/pocket_money/application/pocket_money_providers.dart';
import 'package:wuselwall/features/pocket_money/domain/pocket_money_models.dart';
import 'package:wuselwall/features/pocket_money/ui/kid_money.dart';
import 'package:wuselwall/features/pocket_money/ui/money_text.dart';
import 'package:wuselwall/features/pocket_money/ui/money_widgets.dart';
import 'package:wuselwall/features/pocket_money/ui/request_flow.dart';
import 'package:wuselwall/features/today/application/today_slots.dart';
import 'package:wuselwall/features/today/domain/notice.dart';

/// "Lotta möchte CHF 12 ausgezahlt haben" on a guardian's Heute (the notice
/// `money_request`): *Entscheiden* opens the request with its two answers.
TodayNoticeLook moneyRequestLook(
  BuildContext context,
  WidgetRef ref,
  AppNotice notice,
) {
  final l10n = context.l10n;
  final request = MoneyRequestNotice.fromData(notice.data);
  final amount = request == null
      ? ''
      : context.money(request.amountMinor, request.currency);
  final note = request?.note;
  return (
    icon: Icons.savings_outlined,
    text: note == null || note.isEmpty
        ? l10n.todayNoticeMoneyRequest(notice.name, amount)
        : l10n.todayNoticeMoneyRequestNote(notice.name, amount, note),
    linkLabel: l10n.pocketMoneyNoticeDecide,
    onLink: () {
      final profileId = notice.profileId;
      if (request == null || profileId == null) {
        unawaited(context.push(Routes.pocketMoney));
        return;
      }
      unawaited(
        showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          useSafeArea: true,
          builder: (_) => DecideSheet(
            request: request,
            profileId: profileId,
            childName: notice.name,
          ),
        ),
      );
    },
  );
}

/// The child's answer on Heute, for a child whose phone shows the adult register (the
/// notice `money_decided`): *Zum Konto* opens its account.
TodayNoticeLook moneyDecidedLook(
  BuildContext context,
  WidgetRef ref,
  AppNotice notice,
) {
  final l10n = context.l10n;
  final decision = MoneyDecision.fromData(notice.data);
  return (
    icon: decision?.approved ?? false
        ? Icons.check_circle_outline
        : Icons.chat_bubble_outline,
    text: decision == null
        ? l10n.modulePocketMoneyName
        : decisionWords(context, notice.name, decision),
    linkLabel: l10n.pocketMoneyToAccount,
    onLink: () {
      final actor = ref.read(actingProfileProvider);
      unawaited(
        context.push(
          actor == null ? Routes.pocketMoney : Routes.pocketMoneyChild(actor),
        ),
      );
    },
  );
}

/// A request with its two answers, from Heute's notice: confirm (the payout is booked)
/// or decline with a reason. Both ask for the PIN on a shared device.
class DecideSheet extends ConsumerWidget {
  const DecideSheet({
    required this.request,
    required this.profileId,
    required this.childName,
    super.key,
  });

  final MoneyRequestNotice request;
  final String profileId;
  final String childName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final account = ref.watch(moneyAccountProvider(profileId));
    final amount = context.money(request.amountMinor, request.currency);
    final note = request.note;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Tokens.space4,
        0,
        Tokens.space4,
        Tokens.space4,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.pocketMoneyRequestLine(childName, amount),
                style: theme.textTheme.titleLarge,
              ),
            ),
            if (note != null && note.isNotEmpty) ...[
              const SizedBox(height: Tokens.space1),
              Text(l10n.pocketMoneyRequestNote(note)),
            ],
            if (account != null && !account.wallOnly) ...[
              const SizedBox(height: Tokens.space2),
              Text(
                l10n.pocketMoneyHas(
                  childName,
                  context.money(account.balance, request.currency),
                ),
              ),
            ],
            const SizedBox(height: Tokens.space4),
            FilledButton(
              key: const ValueKey('money-decide-approve'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () async {
                final navigator = Navigator.of(context);
                final done = await approveRequest(
                  context,
                  ref,
                  requestId: request.requestId,
                  profileId: profileId,
                  childName: childName,
                  amountMinor: request.amountMinor,
                  currency: request.currency,
                );
                if (done && navigator.mounted) navigator.pop();
              },
              child: Text(l10n.pocketMoneyApprove),
            ),
            const SizedBox(height: Tokens.space2),
            OutlinedButton(
              key: const ValueKey('money-decide-decline'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () async {
                final navigator = Navigator.of(context);
                final done = await declineRequest(
                  context,
                  ref,
                  requestId: request.requestId,
                  profileId: profileId,
                  childName: childName,
                );
                if (done && navigator.mounted) navigator.pop();
              },
              child: Text(l10n.pocketMoneyDecline),
            ),
            TextButton(
              key: const ValueKey('money-decide-account'),
              onPressed: () {
                Navigator.of(context).pop();
                unawaited(context.push(Routes.pocketMoneyChild(profileId)));
              },
              child: Text(l10n.pocketMoneyToAccount),
            ),
          ],
        ),
      ),
    );
  }
}

/// What a child whose phone shows the adult register sees of its money on Heute: the
/// balance and the goal, under the agenda. Nothing for an adult, who has the notices.
TodayBlock? moneyTodayBlock(Ref ref) {
  if (ref.watch(moneyRoleProvider) != MoneyRole.child) return null;
  final actor = ref.watch(actingProfileProvider);
  if (actor == null) return null;
  final account = ref.watch(moneyAccountProvider(actor));
  if (account == null || account.wallOnly) return null;
  return TodayBlock(
    title: (l10n) => l10n.pocketMoneyMine,
    rows: [_TodayMoneyRow(account: account)],
  );
}

class _TodayMoneyRow extends ConsumerWidget {
  const _TodayMoneyRow({required this.account});

  final MoneyAccount account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final currency = account.currency ?? 'EUR';
    final goal = account.goal;
    if (goal?.reachedAt != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          unawaited(celebrateGoalOnce(context, ref, account: account));
        }
      });
    }
    return InkWell(
      key: const ValueKey('today-money'),
      onTap: () =>
          unawaited(context.push(Routes.pocketMoneyChild(account.profileId))),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Tokens.space4,
          vertical: Tokens.space3,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.savings_outlined),
                const SizedBox(width: Tokens.space3),
                Expanded(
                  child: MoneyAmount(
                    minor: account.balance,
                    currency: currency,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
            if (goal != null) ...[
              const SizedBox(height: Tokens.space2),
              GoalBar(goal: goal, currency: currency),
            ],
          ],
        ),
      ),
    );
  }
}
