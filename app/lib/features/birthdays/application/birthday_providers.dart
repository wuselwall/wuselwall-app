import 'package:flutter/material.dart' show DateUtils;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/time/clock.dart';
import 'package:wuselwall/features/birthdays/application/birthday_list_providers.dart';
import 'package:wuselwall/features/birthdays/domain/birthday_dates.dart';
import 'package:wuselwall/features/birthdays/domain/birthday_entry.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/wusel/application/wusel_settings.dart';

/// Whether the household shows birthdays as an occasion: `ambience.birthdays`, on in
/// every country unless switched off (specs/26 "Seasons and occasions").
bool birthdaysShown(LighterDay day) {
  final stored = day.occasionSwitches['ambience.birthdays'];
  return stored != false && stored != 'off';
}

/// The active members whose birthday is on [day] (local), in board order. A 29 February
/// birthday falls on 1 March in other years, as [nextBirthday] has it.
List<Member> birthdaysOn(DateTime day, Iterable<Member> members) {
  final d = DateTime(day.year, day.month, day.day);
  return [
    for (final m in members)
      if (m.active && m.birthday != null && nextBirthday(m.birthday!, d) == d)
        m,
  ]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
}

/// The active members whose birthday is today, in board order: the sky's balloons,
/// Wusel's party hat and the birthday cards. Birthdays are core: no module's switch
/// hides them.
final birthdaysTodayMembersProvider = Provider.autoDispose<List<Member>>(
  (ref) => birthdaysOn(
    ref.watch(nowProvider.select(DateUtils.dateOnly)),
    ref.watch(membersProvider).value ?? const <Member>[],
  ),
);

/// The members' birthdays on [day] and then the birthday list's, as a calendar
/// surface says them ("Paul wird 8", "Oma wird 70").
List<DayBirthday> dayBirthdays(
  DateTime day,
  Iterable<Member> members,
  Iterable<BirthdayEntry> birthdayList,
) => [
  for (final m in birthdaysOn(day, members))
    DayBirthday(
      name: m.displayName,
      age: switch (ageOn(m.birthday!, day)) {
        final age when age > 0 => age,
        _ => null,
      },
    ),
  ...listedDayBirthdays(day, birthdayList),
];

/// The birthdays of the seven days from [firstDay], one list per day, for the board's
/// day names ("Paul wird 8", specs/27 "Birthdays"): the members', then the birthday
/// list's. All empty when the household switched the birthday occasion off, and while
/// the members load.
final weekBirthdaysProvider = Provider.autoDispose
    .family<List<List<DayBirthday>>, DateTime>((ref, firstDay) {
      final shown = ref.watch(lighterDayProvider.select(birthdaysShown));
      final members = ref.watch(membersProvider).value ?? const <Member>[];
      final listed = ref.watch(birthdayEntriesProvider);
      return [
        for (var i = 0; i < 7; i++)
          shown
              ? dayBirthdays(
                  DateTime(firstDay.year, firstDay.month, firstDay.day + i),
                  members,
                  listed,
                )
              : const <DayBirthday>[],
      ];
    });
