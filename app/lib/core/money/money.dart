import 'package:intl/intl.dart';
import 'package:wuselwall/core/l10n/l10n.dart';

// Money as text (specs/31): amounts are whole minor units (Rappen, cents) in integers
// from the server to the screen and back, never a float. These functions are the one
// place that turns them into text and text into them, for the household's currency in
// the language of the screen.

/// The most a single amount may be, as the server takes it (100 000 000 minor units).
const moneyMaxMinor = 100000000;

/// The currencies a household may keep its pocket money in (`pocket_money.currency`).
const moneyCurrencies = ['CHF', 'EUR', 'GBP', 'USD'];

/// The digits after the decimal separator of [currency]: 2 for all of
/// [moneyCurrencies].
int moneyDecimals(String currency) =>
    NumberFormat.simpleCurrency(locale: 'en', name: currency).decimalDigits ??
    2;

int _unit(String currency) {
  var unit = 1;
  for (var i = 0; i < moneyDecimals(currency); i++) {
    unit *= 10;
  }
  return unit;
}

/// [minor] as the screen writes an amount: "CHF 12.50" in Swiss German, "12,50 €" in
/// German, "£12.50" in English. A whole amount has no decimals ("CHF 12") unless
/// [alwaysDecimals]. A negative amount carries its minus in front of the whole amount
/// ("-CHF 3.50"), in every language the same way.
String formatMoney(
  int minor, {
  required String currency,
  required String locale,
  bool alwaysDecimals = false,
}) {
  final unit = _unit(currency);
  final decimals = moneyDecimals(currency);
  final short = minor % unit == 0 && !alwaysDecimals;
  final format = NumberFormat.simpleCurrency(
    locale: locale,
    name: currency,
    decimalDigits: short ? 0 : decimals,
  );
  final abs = minor.abs();
  // intl formats the whole units, an integer, with zeros for decimals; the minor units
  // replace those zeros as digits. No float is ever involved, whatever the amount.
  var text = format.format(abs ~/ unit);
  if (!short) {
    final separator = format.symbols.DECIMAL_SEP;
    final zeros = format.symbols.ZERO_DIGIT * decimals;
    final at = text.lastIndexOf('$separator$zeros') + separator.length;
    text = text.replaceRange(
      at,
      at + decimals,
      (abs % unit).toString().padLeft(decimals, '0'),
    );
  }
  return minor < 0 ? '-$text' : text;
}

/// The symbol the screen writes beside an amount: "CHF", "€", "£", "$".
String moneySymbol(String currency, String locale) =>
    NumberFormat.simpleCurrency(locale: locale, name: currency).currencySymbol;

/// The decimal separator of [locale]: "," in German, "." in Swiss German and English.
String moneyDecimalSeparator(String locale) =>
    NumberFormat.decimalPattern(locale).symbols.DECIMAL_SEP;

/// [minor] as the number pad shows it while typing, without symbol or grouping:
/// "12,5" stays as typed, an amount given as a start reads "12,50" or "12".
String moneyInputText(
  int minor, {
  required String currency,
  required String locale,
}) {
  final unit = _unit(currency);
  final major = (minor.abs() ~/ unit).toString();
  final rest = minor.abs() % unit;
  if (rest == 0) return major;
  return '$major${moneyDecimalSeparator(locale)}'
      '${rest.toString().padLeft(moneyDecimals(currency), '0')}';
}

/// What was typed on the number pad as minor units: digits and at most one decimal
/// separator of [locale] ("12", "12,5", ",50", "12," all count), at most the
/// currency's decimals. Null for anything else, an empty text, or more than
/// [moneyMaxMinor].
int? parseMoney(
  String text, {
  required String currency,
  required String locale,
}) {
  final separator = moneyDecimalSeparator(locale);
  final decimals = moneyDecimals(currency);
  final parts = text.trim().split(separator);
  if (parts.length > 2) return null;
  final major = parts[0];
  final fraction = parts.length == 2 ? parts[1] : '';
  if (major.isEmpty && fraction.isEmpty) return null;
  final digits = RegExp(r'^[0-9]*$');
  if (!digits.hasMatch(major) || !digits.hasMatch(fraction)) return null;
  if (fraction.length > decimals) return null;
  // More digits than any amount the server takes: refused before an overflow.
  if (major.length > 9) return null;
  final value =
      (major.isEmpty ? 0 : int.parse(major)) * _unit(currency) +
      (fraction.isEmpty ? 0 : int.parse(fraction.padRight(decimals, '0')));
  return value > moneyMaxMinor ? null : value;
}

/// [minor] as a screen reader says it: "12 Franken 50", "1 Euro", "minus 3 pounds 50".
/// Spoken words instead of the symbol, so a reader never spells "C H F" or reads the
/// dot as a full stop.
String spokenMoney(AppLocalizations l10n, int minor, String currency) {
  final unit = _unit(currency);
  final major = minor.abs() ~/ unit;
  final rest = minor.abs() % unit;
  final words = switch (currency) {
    'CHF' => l10n.moneySpokenChf(major),
    'EUR' => l10n.moneySpokenEur(major),
    'GBP' => l10n.moneySpokenGbp(major),
    'USD' => l10n.moneySpokenUsd(major),
    _ => '$major $currency',
  };
  final amount = rest == 0 ? words : '$words $rest';
  return minor < 0 ? l10n.moneySpokenMinus(amount) : amount;
}
