import 'package:wuselwall/features/birthdays/domain/birthday_entry.dart';
import 'package:wuselwall/l10n/generated/app_localizations.dart';

/// "Oma wird 70" for an entry of the birthday list on [day], or whose birthday it is
/// when the family does not know the year: the words a member's birthday gets.
String listedBirthdayText(
  AppLocalizations l10n,
  BirthdayEntry entry,
  DateTime day,
) => switch (entry.ageIn(day.year)) {
  final age? => l10n.countdownBirthdayTurns(entry.name, age),
  null => l10n.countdownBirthdayOf(entry.name),
};

/// "Oma wird 70", or whose birthday it is when the age is unknown.
String dayBirthdayText(AppLocalizations l10n, DayBirthday b) => switch (b.age) {
  final age? => l10n.countdownBirthdayTurns(b.name, age),
  null => l10n.countdownBirthdayOf(b.name),
};
