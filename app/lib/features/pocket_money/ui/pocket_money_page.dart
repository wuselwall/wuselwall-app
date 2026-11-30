import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/async_value_view.dart';
import 'package:wuselwall/core/ui/content_width.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/board/ui/board_primitives.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/pocket_money/application/pocket_money_providers.dart';
import 'package:wuselwall/features/pocket_money/domain/pocket_money_models.dart';
import 'package:wuselwall/features/pocket_money/ui/money_account_page.dart';
import 'package:wuselwall/features/pocket_money/ui/money_text.dart';
import 'package:wuselwall/features/pocket_money/ui/money_widgets.dart';

/// "Taschengeld" for the adults (specs/31): each child with what it has, when the
/// allowance comes next, an open request and how far the goal is. A child's row opens
/// its account. Reached from Heute's request card and from Einstellungen; a child who
/// lands here sees its own account instead.
class PocketMoneyPage extends ConsumerWidget {
  const PocketMoneyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final acting = ref.watch(actingMemberProvider);
    if (acting != null && acting.isChild) {
      return MoneyAccountPage(profileId: acting.id);
    }
    final accounts = ref.watch(moneyAccountsProvider);
    final members = ref.watch(membersProvider).value ?? const <Member>[];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.modulePocketMoneyName)),
      body: AsyncValueView(
        value: accounts,
        onRetry: () => ref.invalidate(moneyAccountsProvider),
        data: (list) {
          final rows = [
            for (final account in list)
              if (!account.wallOnly)
                if (members.where((m) => m.id == account.profileId).firstOrNull
                    case final child?)
                  (child, account),
          ];
          if (rows.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(Tokens.space6),
                child: Text(
                  l10n.pocketMoneyNoChildren,
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ContentWidth(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(moneyAccountsProvider);
                await ref
                    .read(moneyAccountsProvider.future)
                    .catchError((_) => const <MoneyAccount>[]);
              },
              child: ListView(
                padding: const EdgeInsets.all(Tokens.space4),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: Tokens.space3),
                    child: Text(l10n.pocketMoneyIntro),
                  ),
                  for (final (child, account) in rows)
                    PocketMoneyChildCard(child: child, account: account),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// One child on the adults' page.
class PocketMoneyChildCard extends StatelessWidget {
  const PocketMoneyChildCard({
    required this.child,
    required this.account,
    super.key,
  });

  final Member child;
  final MoneyAccount account;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final currency = account.currency ?? 'EUR';
    final rule = account.rule;
    final goal = account.goal;
    final request = account.request;
    String ruleLine(String Function(int) money) => rule == null
        ? l10n.pocketMoneyRuleNone
        : rule.paused
        ? l10n.pocketMoneyRulePaused
        : rule.nextOn == null
        ? ruleWords(context, rule, money)
        : l10n.pocketMoneyNext(
            money(rule.amountMinor),
            context.moneyDay(rule.nextOn!),
          );
    return Card(
      key: ValueKey('money-child-${child.id}'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => unawaited(context.push(Routes.pocketMoneyChild(child.id))),
        child: Padding(
          padding: const EdgeInsets.all(Tokens.space4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  MemberAvatar(
                    member: BoardMember(
                      id: child.id,
                      displayName: child.displayName,
                      color: child.color,
                      kind: MemberKind.child,
                    ),
                    size: 40,
                    growsWithText: true,
                  ),
                  const SizedBox(width: Tokens.space3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          child.displayName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SpokenMoneyText(
                          ruleLine,
                          currency: currency,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  MoneyAmount(
                    minor: account.balance,
                    currency: currency,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: account.balance < 0
                          ? theme.colorScheme.error
                          : null,
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              if (request != null) ...[
                const SizedBox(height: Tokens.space2),
                Row(
                  children: [
                    Icon(Icons.front_hand_outlined, color: context.ww.warning),
                    const SizedBox(width: Tokens.space2),
                    Expanded(
                      child: SpokenMoneyText(
                        (money) => l10n.pocketMoneyRequestLine(
                          child.displayName,
                          money(request.amountMinor),
                        ),
                        currency: currency,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (goal != null) ...[
                const SizedBox(height: Tokens.space3),
                GoalBar(goal: goal, currency: currency),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
