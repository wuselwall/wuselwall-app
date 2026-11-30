import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/money/money.dart';
import 'package:wuselwall/features/pocket_money/domain/pocket_money_models.dart';

/// Money in the language of the screen (specs/31): what is written, and what a screen
/// reader says instead ("12 Franken 50", never "C H F 12 Punkt 50").
extension MoneyText on BuildContext {
  String get _locale => Localizations.localeOf(this).toLanguageTag();

  /// "CHF 12.50", "12,50 €".
  String money(int minor, String currency) =>
      formatMoney(minor, currency: currency, locale: _locale);

  /// "+CHF 5" for money that came in, "-CHF 3.50" for money that went: the history.
  String signedMoney(int minor, String currency) =>
      minor > 0 ? '+${money(minor, currency)}' : money(minor, currency);

  /// What a screen reader says for [minor].
  String spokenMoney(int minor, String currency) =>
      spokenMoneyWords(l10n, minor, currency);

  /// A day as the history writes it: "Sa., 5. Dez." in German.
  String moneyDay(DateTime day) => DateFormat.MMMEd(_locale).format(day);

  /// The weekday [isoWeekday] (1 = Monday) in full.
  String weekdayName(int isoWeekday) =>
      DateFormat.EEEE(_locale).format(DateTime(2024, 1, isoWeekday));
}

/// What a screen reader says for [minor]; the core's [spokenMoney] under a name that
/// does not clash with the extension's.
String spokenMoneyWords(AppLocalizations l10n, int minor, String currency) =>
    spokenMoney(l10n, minor, currency);

/// A booking in plain words, as a child reads its history: "Taschengeld", "Von Oma",
/// "Ausgezahlt: Kiosk".
String bookingWords(AppLocalizations l10n, MoneyBooking booking) {
  final note = booking.note?.trim();
  final hasNote = note != null && note.isNotEmpty;
  return switch (booking.reason) {
    MoneyReason.allowance => l10n.pocketMoneyWordAllowance,
    MoneyReason.opening => l10n.pocketMoneyWordOpening,
    MoneyReason.gift =>
      hasNote ? l10n.pocketMoneyWordGiftFrom(note) : l10n.pocketMoneyWordGift,
    MoneyReason.payout =>
      hasNote
          ? l10n.pocketMoneyWordPayoutFor(note)
          : l10n.pocketMoneyWordPayout,
    MoneyReason.purchase =>
      hasNote
          ? l10n.pocketMoneyWordPurchaseFor(note)
          : l10n.pocketMoneyWordPurchase,
    MoneyReason.adjustment =>
      hasNote
          ? l10n.pocketMoneyWordAdjustmentFor(note)
          : l10n.pocketMoneyWordAdjustment,
  };
}

/// The name of a reason a parent books.
String reasonLabel(AppLocalizations l10n, MoneyReason reason) =>
    switch (reason) {
      MoneyReason.gift => l10n.pocketMoneyReasonGift,
      MoneyReason.payout => l10n.pocketMoneyReasonPayout,
      MoneyReason.purchase => l10n.pocketMoneyReasonPurchase,
      MoneyReason.adjustment => l10n.pocketMoneyReasonAdjustment,
      MoneyReason.opening => l10n.pocketMoneyReasonOpening,
      MoneyReason.allowance => l10n.pocketMoneyWordAllowance,
    };

/// The rule in one line: "CHF 5 jeden Samstag", "EUR 20 am 1. jedes Monats". [money]
/// writes the amount, for the screen or ([SpokenMoneyText]) for a screen reader.
String ruleWords(
  BuildContext context,
  AllowanceRule rule,
  String Function(int minor) money,
) {
  final l10n = context.l10n;
  final amount = money(rule.amountMinor);
  return switch (rule.cadence) {
    MoneyCadence.weekly => l10n.pocketMoneyRuleWeekly(
      amount,
      context.weekdayName(rule.weekday ?? 1),
    ),
    MoneyCadence.monthly when rule.monthLast => l10n.pocketMoneyRuleMonthlyLast(
      amount,
    ),
    MoneyCadence.monthly => l10n.pocketMoneyRuleMonthly(
      amount,
      rule.monthDay ?? 1,
    ),
  };
}

/// A sentence with amounts in it: written as the screen writes money, read out with the
/// amounts in words ("CHF 5 jeden Samstag" is heard as "5 Franken jeden Samstag").
class SpokenMoneyText extends StatelessWidget {
  const SpokenMoneyText(
    this.sentence, {
    required this.currency,
    this.style,
    super.key,
  });

  /// The sentence, given how to write an amount.
  final String Function(String Function(int minor) money) sentence;
  final String currency;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Semantics(
    label: sentence((m) => context.spokenMoney(m, currency)),
    excludeSemantics: true,
    child: Text(sentence((m) => context.money(m, currency)), style: style),
  );
}
