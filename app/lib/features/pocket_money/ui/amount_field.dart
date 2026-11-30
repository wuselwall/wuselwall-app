import 'package:flutter/material.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/money/money.dart';
import 'package:wuselwall/core/ui/amount_pad.dart';
import 'package:wuselwall/features/pocket_money/ui/money_text.dart';

/// A form's amount: shows what was chosen and opens the number pad ([showAmountPad]) to
/// change it. Never a text field: no keyboard, nothing but an amount.
class AmountField extends StatelessWidget {
  const AmountField({
    required this.label,
    required this.currency,
    required this.value,
    required this.onChanged,
    this.padTitle,
    this.check,
    this.max = moneyMaxMinor,
    this.errorText,
    super.key,
  });

  final String label;
  final String currency;
  final int? value;
  final ValueChanged<int> onChanged;
  final String? padTitle;
  final String? Function(int amount)? check;
  final int max;
  final String? errorText;

  Future<void> open(BuildContext context) async {
    final picked = await showAmountPad(
      context,
      currency: currency,
      title: padTitle ?? label,
      initial: value,
      max: max,
      check: check,
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = this.value;
    return Semantics(
      button: true,
      label: label,
      value: value == null
          ? context.l10n.amountPadEmpty
          : context.spokenMoney(value, currency),
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => open(context),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            errorText: errorText,
            border: const OutlineInputBorder(),
            suffixIcon: const Icon(Icons.dialpad_rounded),
          ),
          isEmpty: value == null,
          child: value == null
              ? null
              : Text(
                  context.money(value, currency),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ),
    );
  }
}
