/// A member's birthday as a date (specs/27 "Birthdays"): when it comes next and how old
/// someone is. The calendar, the wall, Wusel and Vorfreude all count with these.
library;

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// The next birthday of [birthday] on or after [today].
DateTime nextBirthday(DateTime birthday, DateTime today) {
  final t = _day(today);
  var next = DateTime(t.year, birthday.month, birthday.day);
  // A birthday on 29 February is celebrated on 1 March in other years (DateTime rolls
  // over), which is what most families do.
  if (next.isBefore(t)) {
    next = DateTime(t.year + 1, birthday.month, birthday.day);
  }
  return next;
}

/// How old someone born on [birthday] is on [date]: whole years, counting the
/// birthday itself. A 29 February birthday is reached on 1 March in other years, as
/// [nextBirthday] has it.
int ageOn(DateTime birthday, DateTime date) {
  final d = _day(date);
  final thisYear = DateTime(d.year, birthday.month, birthday.day);
  final age = d.year - birthday.year;
  return d.isBefore(thisYear) ? age - 1 : age;
}
