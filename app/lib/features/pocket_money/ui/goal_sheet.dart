import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/emoji_picture.dart';
import 'package:wuselwall/core/ui/snackbars.dart';
import 'package:wuselwall/features/calendar/domain/event_icons.dart';
import 'package:wuselwall/features/calendar/ui/event_icon_picker.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/identity/ui/guardian_gate.dart';
import 'package:wuselwall/features/pocket_money/application/money_actions.dart';
import 'package:wuselwall/features/pocket_money/application/pocket_money_providers.dart';
import 'package:wuselwall/features/pocket_money/data/pocket_money_repository.dart';
import 'package:wuselwall/features/pocket_money/domain/pocket_money_models.dart';
import 'package:wuselwall/features/pocket_money/ui/amount_field.dart';

/// The pictures the goal sheet offers first: things children save for. "Mehr" opens the
/// whole picture set of the calendar (#318).
const goalIconRow = [
  'gift', 'bicycle', 'gaming', 'football', 'skateboard', 'headphones', //
  'book', 'guitar', 'theme_park', 'plane',
];

/// Sets, changes or closes a child's savings goal: the child for itself, a guardian for
/// any child (with the PIN on a shared device). [child] is the child the goal is for.
Future<void> openGoalSheet(
  BuildContext context,
  WidgetRef ref, {
  required Member child,
  required String currency,
  SavingsGoal? goal,
}) async {
  final own = ref.read(actingProfileProvider) == child.id;
  if (!own && (!await ensureGuardian(context, ref) || !context.mounted)) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) =>
        GoalSheet(child: child, currency: currency, goal: goal, own: own),
  );
}

class GoalSheet extends ConsumerStatefulWidget {
  const GoalSheet({
    required this.child,
    required this.currency,
    required this.own,
    this.goal,
    super.key,
  });

  final Member child;
  final String currency;

  /// The child sets its own goal (the server takes no profile then).
  final bool own;
  final SavingsGoal? goal;

  @override
  ConsumerState<GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends ConsumerState<GoalSheet> {
  late final _title = TextEditingController(text: widget.goal?.title ?? '');
  late int? _price = widget.goal?.priceMinor;
  late String? _icon = widget.goal?.iconKey ?? 'gift';
  String? _problem;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final title = _title.text.trim();
    final price = _price;
    if (title.isEmpty) {
      setState(() => _problem = l10n.pocketMoneyGoalTitleMissing);
      return;
    }
    if (price == null || price <= 0) {
      setState(() => _problem = l10n.pocketMoneyAmountMissing);
      return;
    }
    setState(() {
      _busy = true;
      _problem = null;
    });
    final result = await ref
        .read(pocketMoneyRepositoryProvider)
        .saveGoal(
          actor: ref.read(actingProfileProvider),
          profileId: widget.own ? null : widget.child.id,
          title: title,
          priceMinor: price,
          iconKey: _icon,
        );
    invalidateMoney(ref, widget.child.id);
    if (!mounted) return;
    switch (result) {
      case Ok():
        Navigator.of(context).pop();
        context.showMessage(l10n.pocketMoneyGoalSaved);
      case Err(:final failure):
        setState(() {
          _busy = false;
          _problem = failure.message(l10n);
        });
    }
  }

  Future<void> _close() async {
    final l10n = context.l10n;
    final goal = widget.goal;
    if (goal == null) return;
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l10n.pocketMoneyGoalClose),
        content: Text(l10n.pocketMoneyGoalCloseConfirm(goal.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const ValueKey('money-goal-close-confirm'),
            onPressed: () => Navigator.of(dialog).pop(true),
            child: Text(l10n.pocketMoneyGoalClose),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    final navigator = Navigator.of(context);
    final closed = await runMoneyWrite<void>(
      context,
      ref,
      profileId: widget.child.id,
      write: (actor) => ref
          .read(pocketMoneyRepositoryProvider)
          .closeGoal(
            actor: actor,
            profileId: widget.own ? null : widget.child.id,
          ),
      done: (l10n, _) => l10n.pocketMoneyGoalClosed,
    );
    if (closed) navigator.pop();
  }

  Future<void> _more() async {
    final picked = await showEventIconChooser(context, selected: _icon);
    if (picked != null) setState(() => _icon = picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final row = [
      ...goalIconRow,
      if (_icon != null && !goalIconRow.contains(_icon)) _icon!,
    ];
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
                widget.goal == null
                    ? l10n.pocketMoneyGoalSet
                    : l10n.pocketMoneyGoalChange,
                style: theme.textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: Tokens.space3),
            TextField(
              key: const ValueKey('money-goal-title'),
              controller: _title,
              maxLength: 60,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: widget.own
                    ? l10n.pocketMoneyGoalTitleOwn
                    : l10n.pocketMoneyGoalTitleFor(widget.child.displayName),
                hintText: l10n.pocketMoneyGoalTitleHint,
                border: const OutlineInputBorder(),
              ),
            ),
            AmountField(
              key: const ValueKey('money-goal-price'),
              label: l10n.pocketMoneyGoalPrice,
              currency: widget.currency,
              value: _price,
              onChanged: (price) => setState(() {
                _price = price;
                _problem = null;
              }),
            ),
            const SizedBox(height: Tokens.space3),
            Text(
              l10n.pocketMoneyGoalPicture,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: Tokens.space2),
            Wrap(
              spacing: Tokens.space1,
              runSpacing: Tokens.space1,
              children: [
                for (final key in row)
                  EventIconTile(
                    key: ValueKey('money-goal-icon-$key'),
                    tooltip: eventIconName(l10n, key),
                    selected: _icon == key,
                    onTap: () => setState(() => _icon = key),
                    child: EmojiPicture(eventIconAsset(key)!, size: 28),
                  ),
                EventIconTile(
                  key: const ValueKey('money-goal-icon-more'),
                  tooltip: l10n.eventIconMoreTooltip,
                  selected: false,
                  onTap: _more,
                  child: const Icon(Icons.apps, size: 22),
                ),
              ],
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
              key: const ValueKey('money-goal-save'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: _busy ? null : _save,
              child: Text(l10n.save),
            ),
            if (widget.goal != null) ...[
              const SizedBox(height: Tokens.space2),
              OutlinedButton(
                key: const ValueKey('money-goal-close'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: _busy ? null : _close,
                child: Text(l10n.pocketMoneyGoalClose),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The currency of [account], or the household's.
String moneyCurrencyOf(WidgetRef ref, MoneyAccount? account) =>
    account?.currency ?? ref.read(moneyCurrencyProvider);
