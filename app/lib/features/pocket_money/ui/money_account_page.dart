import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/async_value_view.dart';
import 'package:wuselwall/core/ui/content_width.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/pocket_money/application/pocket_money_providers.dart';
import 'package:wuselwall/features/pocket_money/data/pocket_money_repository.dart';
import 'package:wuselwall/features/pocket_money/domain/pocket_money_models.dart';
import 'package:wuselwall/features/pocket_money/ui/booking_sheet.dart';
import 'package:wuselwall/features/pocket_money/ui/goal_sheet.dart';
import 'package:wuselwall/features/pocket_money/ui/money_text.dart';
import 'package:wuselwall/features/pocket_money/ui/money_widgets.dart';
import 'package:wuselwall/features/pocket_money/ui/request_flow.dart';
import 'package:wuselwall/features/pocket_money/ui/rule_sheet.dart';

/// One child's account (specs/31), in the register of the device. A guardian sets the
/// allowance, books, decides the open request and may change the goal; another adult
/// reads; the child itself sees what it has, its goal and its bookings in plain words,
/// asks for a payout and sets its own goal. A child never reaches a sibling's: the
/// server answers no such account, and then nothing is asked for at all.
class MoneyAccountPage extends ConsumerWidget {
  const MoneyAccountPage({required this.profileId, super.key});

  final String profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final members = ref.watch(membersProvider).value ?? const <Member>[];
    final child = members.where((m) => m.id == profileId).firstOrNull;
    final accounts = ref.watch(moneyAccountsProvider);
    final own = ref.watch(actingProfileProvider) == profileId;
    // The child's name only with an account the person may see: a child that opens a
    // sibling's link learns nothing of the sibling, not even the name.
    final visible =
        accounts.value?.any((a) => a.profileId == profileId && !a.wallOnly) ??
        false;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          own
              ? l10n.pocketMoneyMine
              : visible
              ? child?.displayName ?? l10n.modulePocketMoneyName
              : l10n.modulePocketMoneyName,
        ),
      ),
      body: AsyncValueView(
        value: accounts,
        onRetry: () => ref.invalidate(moneyAccountsProvider),
        data: (list) {
          final account = list
              .where((a) => a.profileId == profileId && !a.wallOnly)
              .firstOrNull;
          if (account == null || child == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(Tokens.space6),
                child: Text(
                  l10n.pocketMoneyNoAccount,
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ContentWidth(
            child: _AccountBody(child: child, account: account, own: own),
          );
        },
      ),
    );
  }
}

class _AccountBody extends ConsumerWidget {
  const _AccountBody({
    required this.child,
    required this.account,
    required this.own,
  });

  final Member child;
  final MoneyAccount account;
  final bool own;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final role = ref.watch(moneyRoleProvider);
    final guardian = role == MoneyRole.guardian;
    final currency = account.currency ?? 'EUR';
    final rule = account.rule;
    final goal = account.goal;
    final request = account.request;
    final history = ref.watch(moneyHistoryProvider(child.id));
    final canGoal = own || guardian;

    return RefreshIndicator(
      onRefresh: () async {
        ref
          ..invalidate(moneyAccountsProvider)
          ..invalidate(moneyHistoryProvider(child.id));
        await ref
            .read(moneyAccountsProvider.future)
            .catchError((_) => const <MoneyAccount>[]);
      },
      child: ListView(
        padding: const EdgeInsets.all(Tokens.space4),
        children: [
          // What the child has.
          Card(
            child: Padding(
              padding: const EdgeInsets.all(Tokens.space4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    own ? l10n.pocketMoneyYouHave : l10n.pocketMoneyBalance,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: Tokens.space1),
                  MoneyAmount(
                    key: const ValueKey('money-account-balance'),
                    minor: account.balance,
                    currency: currency,
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: account.balance < 0
                          ? theme.colorScheme.error
                          : null,
                    ),
                  ),
                  if (rule != null) ...[
                    const SizedBox(height: Tokens.space2),
                    SpokenMoneyText(
                      (money) => rule.paused
                          ? l10n.pocketMoneyRulePausedLine(
                              ruleWords(context, rule, money),
                            )
                          : rule.nextOn == null
                          ? ruleWords(context, rule, money)
                          : l10n.pocketMoneyRuleNextLine(
                              ruleWords(context, rule, money),
                              context.moneyDay(rule.nextOn!),
                            ),
                      currency: currency,
                    ),
                  ],
                  if (own && request == null) ...[
                    const SizedBox(height: Tokens.space3),
                    FilledButton.icon(
                      key: const ValueKey('money-ask'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                      ),
                      onPressed: () =>
                          askForPayout(context, ref, account: account),
                      icon: const Icon(Icons.payments_outlined),
                      label: Text(l10n.pocketMoneyAskPayout),
                    ),
                  ],
                  if (guardian) ...[
                    const SizedBox(height: Tokens.space3),
                    FilledButton.icon(
                      key: const ValueKey('money-book'),
                      onPressed: () => openBookingSheet(
                        context,
                        ref,
                        child: child,
                        account: account,
                        offerOpening: _offerOpening(history.value),
                      ),
                      icon: const Icon(Icons.add_card_outlined),
                      label: Text(l10n.pocketMoneyBook),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (request != null)
            _RequestCard(
              child: child,
              request: request,
              currency: currency,
              own: own,
              guardian: guardian,
            ),
          // The goal.
          Card(
            child: Padding(
              padding: const EdgeInsets.all(Tokens.space4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.pocketMoneyGoal,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: Tokens.space2),
                  if (goal != null) ...[
                    GoalBar(goal: goal, currency: currency, large: own),
                    if (goal.priceMinor case final price?)
                      Padding(
                        padding: const EdgeInsets.only(top: Tokens.space1),
                        child: SpokenMoneyText(
                          (money) => l10n.pocketMoneyGoalOf(
                            money(account.balance.clamp(0, price)),
                            money(price),
                          ),
                          currency: currency,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                  ] else
                    Text(l10n.pocketMoneyGoalNone),
                  if (canGoal)
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton.icon(
                        key: const ValueKey('money-goal-edit'),
                        onPressed: () => openGoalSheet(
                          context,
                          ref,
                          child: child,
                          currency: currency,
                          goal: goal,
                        ),
                        icon: Icon(
                          goal == null
                              ? Icons.flag_outlined
                              : Icons.edit_outlined,
                        ),
                        label: Text(
                          goal == null
                              ? l10n.pocketMoneyGoalSet
                              : l10n.pocketMoneyGoalChange,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          // The allowance: a guardian's to set; the others read it above.
          if (guardian)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(Tokens.space4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.pocketMoneyAllowance,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: Tokens.space2),
                    SpokenMoneyText(
                      (money) => rule == null
                          ? l10n.pocketMoneyRuleNone
                          : ruleWords(context, rule, money),
                      currency: currency,
                    ),
                    if (rule != null && rule.paused)
                      Text(
                        l10n.pocketMoneyRulePaused,
                        style: TextStyle(color: context.ww.warning),
                      ),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: Tokens.space2,
                      children: [
                        TextButton.icon(
                          key: const ValueKey('money-rule-edit'),
                          onPressed: () => openRuleSheet(
                            context,
                            ref,
                            child: child,
                            currency: currency,
                            rule: rule,
                          ),
                          icon: const Icon(Icons.event_repeat_outlined),
                          label: Text(
                            rule == null
                                ? l10n.pocketMoneyRuleSet
                                : l10n.pocketMoneyRuleChange,
                          ),
                        ),
                        if (rule != null)
                          TextButton.icon(
                            key: const ValueKey('money-rule-pause'),
                            onPressed: () => setRulePaused(
                              context,
                              ref,
                              child: child,
                              paused: !rule.paused,
                            ),
                            icon: Icon(
                              rule.paused
                                  ? Icons.play_arrow_rounded
                                  : Icons.pause_rounded,
                            ),
                            label: Text(
                              rule.paused
                                  ? l10n.pocketMoneyRuleResume
                                  : l10n.pocketMoneyRulePause,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: Tokens.space3),
          Semantics(
            header: true,
            child: Text(
              l10n.pocketMoneyHistory,
              style: theme.textTheme.titleMedium,
            ),
          ),
          AsyncValueView(
            value: history,
            onRetry: () => ref.invalidate(moneyHistoryProvider(child.id)),
            data: (page) =>
                _History(profileId: child.id, first: page, currency: currency),
          ),
        ],
      ),
    );
  }

  /// The opening balance is offered until the history shows one. A history longer
  /// than its first page that shows none may still have one further back: the server
  /// answers the one there instead of booking a second.
  static bool _offerOpening(MoneyHistoryPage? page) =>
      page == null || !page.items.any((b) => b.reason == MoneyReason.opening);
}

/// The open request: a guardian confirms or declines it, the child may take it back.
class _RequestCard extends ConsumerWidget {
  const _RequestCard({
    required this.child,
    required this.request,
    required this.currency,
    required this.own,
    required this.guardian,
  });

  final Member child;
  final MoneyRequest request;
  final String currency;
  final bool own;
  final bool guardian;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final note = request.note;
    return Card(
      key: const ValueKey('money-request'),
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(Tokens.space4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SpokenMoneyText(
              (money) => own
                  ? l10n.pocketMoneyAskWaiting(money(request.amountMinor))
                  : l10n.pocketMoneyRequestLine(
                      child.displayName,
                      money(request.amountMinor),
                    ),
              currency: currency,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (note != null && note.isNotEmpty)
              Text(l10n.pocketMoneyRequestNote(note)),
            const SizedBox(height: Tokens.space2),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: Tokens.space2,
              runSpacing: Tokens.space1,
              children: [
                if (own)
                  OutlinedButton(
                    key: const ValueKey('money-request-withdraw'),
                    onPressed: () =>
                        withdrawRequest(context, ref, profileId: child.id),
                    child: Text(l10n.pocketMoneyAskWithdraw),
                  ),
                if (guardian) ...[
                  OutlinedButton(
                    key: const ValueKey('money-request-decline'),
                    onPressed: () => declineRequest(
                      context,
                      ref,
                      requestId: request.id,
                      profileId: child.id,
                      childName: child.displayName,
                    ),
                    child: Text(l10n.pocketMoneyDecline),
                  ),
                  FilledButton(
                    key: const ValueKey('money-request-approve'),
                    onPressed: () => approveRequest(
                      context,
                      ref,
                      requestId: request.id,
                      profileId: child.id,
                      childName: child.displayName,
                      amountMinor: request.amountMinor,
                      currency: currency,
                    ),
                    child: Text(l10n.pocketMoneyApprove),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The bookings, newest first: the first page from the provider, older pages on request.
class _History extends ConsumerStatefulWidget {
  const _History({
    required this.profileId,
    required this.first,
    required this.currency,
  });

  final String profileId;
  final MoneyHistoryPage first;
  final String currency;

  @override
  ConsumerState<_History> createState() => _HistoryState();
}

class _HistoryState extends ConsumerState<_History> {
  final _older = <MoneyBooking>[];
  String? _next;
  bool _loading = false;
  MoneyHistoryPage? _from;

  void _reset() {
    if (identical(_from, widget.first)) return;
    _from = widget.first;
    _older.clear();
    _next = widget.first.nextBefore;
  }

  Future<void> _more() async {
    final before = _next;
    if (before == null || _loading) return;
    setState(() => _loading = true);
    final result = await ref
        .read(pocketMoneyRepositoryProvider)
        .history(
          actor: ref.read(actingProfileProvider),
          profileId: widget.profileId,
          before: before,
        );
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (result case Ok(:final value)) {
        _older.addAll(value.items);
        _next = value.nextBefore;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    _reset();
    final l10n = context.l10n;
    final items = [...widget.first.items, ..._older];
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: Tokens.space3),
        child: Text(l10n.pocketMoneyHistoryEmpty),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final b in items)
          BookingRow(booking: b, currency: widget.currency),
        if (_next != null)
          TextButton(
            key: const ValueKey('money-history-more'),
            onPressed: _loading ? null : _more,
            child: Text(l10n.pocketMoneyHistoryMore),
          ),
      ],
    );
  }
}
