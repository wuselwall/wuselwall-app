import 'package:flutter/foundation.dart';

/// One birthday of the family's birthday list (specs/27 "The birthday list"): somebody
/// outside the household, such as a grandmother or a friend. Not a member: it has a
/// name, a day and, when the family knows it, the year of birth.
@immutable
class BirthdayEntry {
  const BirthdayEntry({
    required this.id,
    required this.name,
    required this.month,
    required this.day,
    this.birthYear,
    this.countdown,
  });

  factory BirthdayEntry.fromJson(Map<String, dynamic> json) => BirthdayEntry(
    id: json['id'] as String,
    name: json['name'] as String,
    month: (json['month'] as num).toInt(),
    day: (json['day'] as num).toInt(),
    birthYear: (json['birth_year'] as num?)?.toInt(),
    countdown: json['countdown'] as bool?,
  );

  final String id;
  final String name;

  /// 1 to 12.
  final int month;

  /// 1 to 31; 29 February is celebrated on 1 March in other years.
  final int day;

  /// Null when the family does not know it: the birthday shows without an age.
  final int? birthYear;

  /// Whether the family counts down to it: null follows the family's setting
  /// (`rituals.countdown_birthday_list`), true and false come before it.
  final bool? countdown;

  /// The birthday in [year] (local). 29 February falls on 1 March in a year without
  /// one, as a member's does.
  DateTime inYear(int year) => DateTime(year, month, day);

  /// The next birthday on or after [today].
  DateTime nextFrom(DateTime today) {
    final t = DateTime(today.year, today.month, today.day);
    final thisYear = inYear(t.year);
    return thisYear.isBefore(t) ? inYear(t.year + 1) : thisYear;
  }

  /// Whether the birthday is on [date].
  bool isOn(DateTime date) =>
      inYear(date.year) == DateTime(date.year, date.month, date.day);

  /// The age reached on the birthday in [year]; null without a year of birth, and for
  /// a year in which nobody has an age yet.
  int? ageIn(int year) {
    final born = birthYear;
    if (born == null) return null;
    final age = year - born;
    return age > 0 ? age : null;
  }

  /// Whether it counts down, given the family's setting [byDefault].
  bool countsDown({required bool byDefault}) => countdown ?? byDefault;
}

/// The entries whose birthday is on [day], by name.
List<BirthdayEntry> listedBirthdaysOn(
  DateTime day,
  Iterable<BirthdayEntry> entries,
) => [
  for (final e in entries)
    if (e.isOn(day)) e,
]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

/// Whether [month] has a [day]: 29 February counts, 30 February and 31 April do not.
bool isBirthdayDay(int month, int day) {
  if (month < 1 || month > 12 || day < 1) return false;
  return day <= DateTime(2000, month + 1, 0).day;
}

/// One birthday on one day, whoever's it is: a member's or one of the birthday list.
/// What a calendar surface needs to say "Oma wird 70".
@immutable
class DayBirthday {
  const DayBirthday({required this.name, this.age, this.entry});

  final String name;

  /// The age reached that day; null when unknown.
  final int? age;

  /// The entry of the birthday list; null for a member's birthday.
  final BirthdayEntry? entry;
}

/// The birthday list's birthdays on [day], by name.
List<DayBirthday> listedDayBirthdays(
  DateTime day,
  Iterable<BirthdayEntry> entries,
) => [
  for (final e in listedBirthdaysOn(day, entries))
    DayBirthday(name: e.name, age: e.ageIn(day.year), entry: e),
];
