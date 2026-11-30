import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/time/clock.dart';
import 'package:wuselwall/core/ui/snackbars.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/identity/ui/guardian_gate.dart';
import 'package:wuselwall/features/pocket_money/application/money_actions.dart';
import 'package:wuselwall/features/pocket_money/data/pocket_money_repository.dart';
import 'package:wuselwall/features/pocket_money/domain/pocket_money_models.dart';
import 'package:wuselwall/features/pocket_money/ui/amount_field.dart';
import 'package:wuselwall/features/pocket_money/ui/money_text.dart';

/// Sets or changes a child's allowance (a guardian's, with the PIN on a shared device):
/// an amount, weekly on a weekday or monthly on a day (1–28 or the last), from a start
/// that is not in the past. No amount is preset: families differ too much.
Future<void> openRuleSheet(
  BuildContext context,
  WidgetRef ref, {
  required Member child,
  required String currency,
  AllowanceRule? rule,
}) async {
  if (!await ensureGuardian(context, ref) || !context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => RuleSheet(child: child, currency: currency, rule: rule),
  );
}

/// Pauses or resumes a child's allowance.
Future<void> setRulePaused(
  BuildContext context,
  WidgetRef ref, {
  required Member child,
  required bool paused,
}) async {
  if (!await ensureGuardian(context, ref) || !context.mounted) return;
  await runMoneyWrite<void>(
    context,
    ref,
    profileId: child.id,
    write: (actor) => ref
        .read(pocketMoneyRepositoryProvider)
        .pauseRule(actor: actor, profileId: child.id, paused: paused),
    done: (l10n, _) => paused
        ? l10n.pocketMoneyRulePausedDone(child.displayName)
        : l10n.pocketMoneyRuleResumedDone(child.displayName),
  );
}

class RuleSheet extends ConsumerStatefulWidget {
  const RuleSheet({
    required this.child,
    required this.currency,
    this.rule,
    super.key,
  });

  final Member child;
  final String currency;
  final AllowanceRule? rule;

  @override
  ConsumerState<RuleSheet> createState() => _RuleSheetState();
}

class _RuleSheetState extends ConsumerState<RuleSheet> {
  late int? _amount = widget.rule?.amountMinor;
  late MoneyCadence _cadence = widget.rule?.cadence ?? MoneyCadence.weekly;
  late int _weekday = widget.rule?.weekday ?? DateTime.saturday;

  /// 1–28, or 0 for the month's last day.
  late int _monthDay = widget.rule == null
      ? 1
      : widget.rule!.monthLast
      ? 0
      : widget.rule!.monthDay ?? 1;
  late DateTime _startsOn;
  String? _problem;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final now = ref.read(nowProvider);
    _startsOn = widget.rule?.startsOn ?? DateTime(now.year, now.month, now.day);
  }

  DateTime get _today {
    final now = ref.read(nowProvider);
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> _pickStart() async {
    final today = _today;
    final picked = await showDatePicker(
      context: context,
      initialDate: _startsOn.isBefore(today) ? today : _startsOn,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _startsOn = picked);
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final amount = _amount;
    if (amount == null || amount <= 0) {
      setState(() => _problem = l10n.pocketMoneyAmountMissing);
      return;
    }
    setState(() {
      _busy = true;
      _problem = null;
    });
    final result = await ref
        .read(pocketMoneyRepositoryProvider)
        .saveRule(
          actor: ref.read(actingProfileProvider),
          profileId: widget.child.id,
          amountMinor: amount,
          cadence: _cadence,
          weekday: _weekday,
          monthDay: _monthDay == 0 ? null : _monthDay,
          monthLast: _monthDay == 0,
          // An existing rule keeps its start unless it was moved: a start the server
          // does not get would be today, and move the rule.
          startsOn: _startsOn,
        );
    invalidateMoney(ref, widget.child.id);
    if (!mounted) return;
    switch (result) {
      case Ok(:final value):
        Navigator.of(context).pop();
        context.showMessage(
          value == null
              ? l10n.pocketMoneyRuleSaved
              : l10n.pocketMoneyRuleSavedNext(context.moneyDay(value)),
        );
      case Err(:final failure):
        setState(() {
          _busy = false;
          _problem = failure.message(l10n);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final narrowDay = DateFormat.E(locale);
    final startInPast = _startsOn.isBefore(_today);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        Tokens.space4,
        0,
        Tokens.space4,
        Tokens.space4 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.pocketMoneyRuleTitle(widget.child.displayName),
                style: theme.textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: Tokens.space3),
            AmountField(
              key: const ValueKey('money-rule-amount'),
              label: l10n.pocketMoneyAmount,
              currency: widget.currency,
              value: _amount,
              onChanged: (amount) => setState(() {
                _amount = amount;
                _problem = null;
              }),
            ),
            const SizedBox(height: Tokens.space3),
            SegmentedButton<MoneyCadence>(
              segments: [
                ButtonSegment(
                  value: MoneyCadence.weekly,
                  label: Text(l10n.pocketMoneyRuleWeeklyLabel),
                ),
                ButtonSegment(
                  value: MoneyCadence.monthly,
                  label: Text(l10n.pocketMoneyRuleMonthlyLabel),
                ),
              ],
              selected: {_cadence},
              onSelectionChanged: (s) => setState(() => _cadence = s.first),
            ),
            const SizedBox(height: Tokens.space3),
            if (_cadence == MoneyCadence.weekly)
              Wrap(
                spacing: Tokens.space1,
                runSpacing: Tokens.space1,
                children: [
                  for (var d = 1; d <= 7; d++)
                    Semantics(
                      label: context.weekdayName(d),
                      selected: _weekday == d,
                      excludeSemantics: true,
                      child: ChoiceChip(
                        key: ValueKey('money-rule-weekday-$d'),
                        label: Text(narrowDay.format(DateTime(2024, 1, d))),
                        selected: _weekday == d,
                        onSelected: (_) => setState(() => _weekday = d),
                      ),
                    ),
                ],
              )
            else
              DropdownButtonFormField<int>(
                key: const ValueKey('money-rule-month-day'),
                initialValue: _monthDay,
                decoration: InputDecoration(
                  labelText: l10n.pocketMoneyRuleMonthDay,
                  border: const OutlineInputBorder(),
                ),
                items: [
                  for (var d = 1; d <= 28; d++)
                    DropdownMenuItem(
                      value: d,
                      child: Text(l10n.pocketMoneyRuleDayOfMonth(d)),
                    ),
                  DropdownMenuItem(
                    value: 0,
                    child: Text(l10n.pocketMoneyRuleLastDay),
                  ),
                ],
                onChanged: (d) => setState(() => _monthDay = d ?? 1),
              ),
            const SizedBox(height: Tokens.space2),
            ListTile(
              key: const ValueKey('money-rule-start'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_outlined),
              title: Text(l10n.pocketMoneyRuleStarts),
              subtitle: Text(context.moneyDay(_startsOn)),
              trailing: const Icon(Icons.edit_calendar_outlined),
              onTap: _pickStart,
            ),
            Text(
              startInPast
                  ? l10n.pocketMoneyRuleStartedHelp
                  : l10n.pocketMoneyRuleStartsHelp(widget.child.displayName),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: Tokens.space3),
            if (_problem case final problem?)
              Padding(
                padding: const EdgeInsets.only(bottom: Tokens.space2),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    problem,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              ),
            FilledButton(
              key: const ValueKey('money-rule-save'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: _busy ? null : _save,
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }
}
