import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/amount_pad.dart';
import 'package:wuselwall/core/ui/snackbars.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/ui/guardian_gate.dart';
import 'package:wuselwall/features/pocket_money/application/money_actions.dart';
import 'package:wuselwall/features/pocket_money/application/pocket_money_providers.dart';
import 'package:wuselwall/features/pocket_money/data/pocket_money_repository.dart';
import 'package:wuselwall/features/pocket_money/domain/pocket_money_models.dart';
import 'package:wuselwall/features/pocket_money/ui/money_text.dart';

/// "Auszahlen lassen" (specs/31): the child picks an amount on the number pad and may say
/// what it is for; a guardian decides. More than the child has is refused with a friendly
/// sentence unless the family allows advances. One open request at a time.
Future<void> askForPayout(
  BuildContext context,
  WidgetRef ref, {
  required MoneyAccount account,
  int? amount,
}) async {
  final l10n = context.l10n;
  final currency = account.currency ?? 'EUR';
  final advance = ref.read(moneyAllowAdvanceProvider);
  final picked = await showAmountPad(
    context,
    currency: currency,
    title: l10n.pocketMoneyAskTitle,
    initial: amount,
    check: (value) => !advance && value > account.balance
        ? l10n.pocketMoneyAskTooMuch(context.money(account.balance, currency))
        : null,
  );
  if (picked == null || !context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _AskSheet(account: account, amount: picked),
  );
}

class _AskSheet extends ConsumerStatefulWidget {
  const _AskSheet({required this.account, required this.amount});

  final MoneyAccount account;
  final int amount;

  @override
  ConsumerState<_AskSheet> createState() => _AskSheetState();
}

class _AskSheetState extends ConsumerState<_AskSheet> {
  final _note = TextEditingController();
  bool _busy = false;
  String? _problem;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l10n = context.l10n;
    setState(() {
      _busy = true;
      _problem = null;
    });
    final note = _note.text.trim();
    final result = await ref
        .read(pocketMoneyRepositoryProvider)
        .request(
          actor: ref.read(actingProfileProvider),
          amountMinor: widget.amount,
          note: note.isEmpty ? null : note,
        );
    invalidateMoney(ref, widget.account.profileId);
    if (!mounted) return;
    switch (result) {
      case Ok():
        Navigator.of(context).pop();
        context.showMessage(l10n.pocketMoneyAskSent);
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
    final currency = widget.account.currency ?? 'EUR';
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
              label: l10n.pocketMoneyAskConfirm(
                context.spokenMoney(widget.amount, currency),
              ),
              excludeSemantics: true,
              child: Text(
                l10n.pocketMoneyAskConfirm(
                  context.money(widget.amount, currency),
                ),
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: Tokens.space3),
            TextField(
              key: const ValueKey('money-ask-note'),
              controller: _note,
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.pocketMoneyAskNote,
                hintText: l10n.pocketMoneyNoteWhatHint,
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
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              ),
            FilledButton.icon(
              key: const ValueKey('money-ask-send'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              onPressed: _busy ? null : _send,
              icon: const Icon(Icons.send_rounded),
              label: Text(l10n.pocketMoneyAskSend),
            ),
          ],
        ),
      ),
    );
  }
}

/// The child takes its open request back.
Future<void> withdrawRequest(
  BuildContext context,
  WidgetRef ref, {
  required String profileId,
}) => runMoneyWrite<void>(
  context,
  ref,
  profileId: profileId,
  write: (actor) =>
      ref.read(pocketMoneyRepositoryProvider).withdraw(actor: actor),
  done: (l10n, _) => l10n.pocketMoneyAskWithdrawn,
);

/// A guardian confirms a request: the payout is booked at once (specs/31 "Deciding"),
/// with the PIN on a shared device, as for a reward. True when it went through.
Future<bool> approveRequest(
  BuildContext context,
  WidgetRef ref, {
  required String requestId,
  required String profileId,
  required String childName,
  required int amountMinor,
  required String currency,
}) async {
  if (!await ensureGuardian(context, ref) || !context.mounted) return false;
  final amount = context.money(amountMinor, currency);
  return runMoneyWrite<void>(
    context,
    ref,
    profileId: profileId,
    write: (actor) => ref
        .read(pocketMoneyRepositoryProvider)
        .decide(actor: actor, requestId: requestId, approve: true),
    done: (l10n, _) => l10n.pocketMoneyApproved(amount, childName),
  );
}

/// A guardian declines a request with a short reason the child reads. True when it
/// went through.
Future<bool> declineRequest(
  BuildContext context,
  WidgetRef ref, {
  required String requestId,
  required String profileId,
  required String childName,
}) async {
  if (!await ensureGuardian(context, ref) || !context.mounted) return false;
  final reason = await showDialog<String>(
    context: context,
    builder: (_) => _DeclineDialog(childName: childName),
  );
  if (reason == null || !context.mounted) return false;
  return runMoneyWrite<void>(
    context,
    ref,
    profileId: profileId,
    write: (actor) => ref
        .read(pocketMoneyRepositoryProvider)
        .decide(
          actor: actor,
          requestId: requestId,
          approve: false,
          reason: reason,
        ),
    done: (l10n, _) => l10n.pocketMoneyDeclined(childName),
  );
}

class _DeclineDialog extends StatefulWidget {
  const _DeclineDialog({required this.childName});

  final String childName;

  @override
  State<_DeclineDialog> createState() => _DeclineDialogState();
}

class _DeclineDialogState extends State<_DeclineDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = _reason.text.trim();
    return AlertDialog(
      title: Text(l10n.pocketMoneyDeclineTitle),
      content: TextField(
        key: const ValueKey('money-decline-reason'),
        controller: _reason,
        autofocus: true,
        maxLength: 120,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: l10n.pocketMoneyDeclineLabel(widget.childName),
          hintText: l10n.pocketMoneyDeclineHint,
        ),
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const ValueKey('money-decline-send'),
          onPressed: text.isEmpty
              ? null
              : () => Navigator.of(context).pop(text),
          child: Text(l10n.pocketMoneyDecline),
        ),
      ],
    );
  }
}
