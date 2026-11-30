import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/snackbars.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/identity/ui/guardian_gate.dart';
import 'package:wuselwall/features/pocket_money/application/money_actions.dart';
import 'package:wuselwall/features/pocket_money/application/pocket_money_providers.dart';
import 'package:wuselwall/features/pocket_money/data/pocket_money_repository.dart';
import 'package:wuselwall/features/pocket_money/domain/pocket_money_models.dart';
import 'package:wuselwall/features/pocket_money/ui/amount_field.dart';
import 'package:wuselwall/features/pocket_money/ui/money_text.dart';

/// "Buchen" for a guardian (specs/31): a gift, a payout, a purchase the parents paid, a
/// correction with its note, or the opening balance once. Asks for the PIN on a shared
/// device first.
Future<void> openBookingSheet(
  BuildContext context,
  WidgetRef ref, {
  required Member child,
  required MoneyAccount account,
  bool offerOpening = true,
}) async {
  if (!await ensureGuardian(context, ref) || !context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => BookingSheet(
      child: child,
      account: account,
      offerOpening: offerOpening,
    ),
  );
}

class BookingSheet extends ConsumerStatefulWidget {
  const BookingSheet({
    required this.child,
    required this.account,
    this.offerOpening = true,
    super.key,
  });

  final Member child;
  final MoneyAccount account;

  /// Whether the opening balance is still to be booked (one per child).
  final bool offerOpening;

  @override
  ConsumerState<BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends ConsumerState<BookingSheet> {
  /// Made when the sheet opens and sent with every try: a retry after a lost answer
  /// books nothing twice (specs/31 "Idempotency").
  final String _key = const Uuid().v4();

  MoneyReason _reason = MoneyReason.gift;
  int? _amount;

  /// An adjustment takes money away when true.
  bool _subtract = false;
  final _note = TextEditingController();
  String? _problem;
  bool _busy = false;

  String get _currency => widget.account.currency ?? 'EUR';

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  /// A correction may take the balance below zero; a payout or a purchase only where
  /// the family allows advances (`pocket_money.allow_advance`).
  String? _check(AppLocalizations l10n, int amount) {
    if (_reason.debit &&
        !ref.read(moneyAllowAdvanceProvider) &&
        amount > widget.account.balance) {
      return l10n.pocketMoneyBelowZero(
        widget.child.displayName,
        context.money(widget.account.balance, _currency),
      );
    }
    return null;
  }

  Future<void> _book() async {
    final l10n = context.l10n;
    final amount = _amount;
    final note = _note.text.trim();
    if (amount == null || amount <= 0) {
      setState(() => _problem = l10n.pocketMoneyAmountMissing);
      return;
    }
    if (_reason == MoneyReason.adjustment && note.isEmpty) {
      setState(() => _problem = l10n.pocketMoneyNoteRequired);
      return;
    }
    if (_check(l10n, amount) case final problem?) {
      setState(() => _problem = problem);
      return;
    }
    setState(() {
      _busy = true;
      _problem = null;
    });
    final result = await ref
        .read(pocketMoneyRepositoryProvider)
        .book(
          actor: ref.read(actingProfileProvider),
          key: _key,
          profileId: widget.child.id,
          reason: _reason,
          amountMinor: _reason == MoneyReason.adjustment && _subtract
              ? -amount
              : amount,
          note: note.isEmpty ? null : note,
        );
    invalidateMoney(ref, widget.child.id);
    if (!mounted) return;
    switch (result) {
      case Ok(:final value):
        Navigator.of(context).pop();
        context.showMessage(
          l10n.pocketMoneyBooked(context.money(value.balanceMinor, _currency)),
        );
      case Err(:final failure):
        // The sheet stays, with what was entered: trying again sends the same key.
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
    final name = widget.child.displayName;
    final reasons = [
      for (final r in MoneyReason.booked)
        if (r != MoneyReason.opening || widget.offerOpening) r,
    ];
    final noteLabel = switch (_reason) {
      MoneyReason.gift => l10n.pocketMoneyGiftFrom,
      MoneyReason.adjustment => l10n.pocketMoneyNoteWhy,
      MoneyReason.opening => l10n.pocketMoneyNoteOptional,
      _ => l10n.pocketMoneyNoteWhat,
    };
    final noteHint = switch (_reason) {
      MoneyReason.gift => l10n.pocketMoneyGiftFromHint,
      MoneyReason.adjustment => null,
      MoneyReason.opening => null,
      _ => l10n.pocketMoneyNoteWhatHint,
    };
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
                l10n.pocketMoneyBookTitle(name),
                style: theme.textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: Tokens.space3),
            Wrap(
              spacing: Tokens.space2,
              runSpacing: Tokens.space2,
              children: [
                for (final r in reasons)
                  ChoiceChip(
                    key: ValueKey('money-reason-${r.name}'),
                    label: Text(reasonLabel(l10n, r)),
                    selected: _reason == r,
                    onSelected: (_) => setState(() {
                      _reason = r;
                      _problem = null;
                    }),
                  ),
              ],
            ),
            if (_reason == MoneyReason.adjustment) ...[
              const SizedBox(height: Tokens.space3),
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                    value: false,
                    icon: const Icon(Icons.add),
                    label: Text(l10n.pocketMoneyAdjustAdd),
                  ),
                  ButtonSegment(
                    value: true,
                    icon: const Icon(Icons.remove),
                    label: Text(l10n.pocketMoneyAdjustSubtract),
                  ),
                ],
                selected: {_subtract},
                onSelectionChanged: (s) => setState(() => _subtract = s.first),
              ),
            ],
            if (_reason == MoneyReason.opening) ...[
              const SizedBox(height: Tokens.space2),
              Text(l10n.pocketMoneyOpeningHelp(name)),
            ],
            const SizedBox(height: Tokens.space3),
            AmountField(
              key: const ValueKey('money-book-amount'),
              label: l10n.pocketMoneyAmount,
              currency: _currency,
              value: _amount,
              check: (amount) => _check(l10n, amount),
              onChanged: (amount) => setState(() {
                _amount = amount;
                _problem = null;
              }),
            ),
            const SizedBox(height: Tokens.space3),
            TextField(
              key: const ValueKey('money-book-note'),
              controller: _note,
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: noteLabel,
                hintText: noteHint,
                border: const OutlineInputBorder(),
              ),
            ),
            if (_problem case final problem?)
              Padding(
                padding: const EdgeInsets.only(bottom: Tokens.space2),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    problem,
                    key: const ValueKey('money-book-problem'),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              ),
            FilledButton(
              key: const ValueKey('money-book-save'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: _busy ? null : _book,
              child: Text(l10n.pocketMoneyBook),
            ),
          ],
        ),
      ),
    );
  }
}
