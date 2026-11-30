import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/core/ui/swipe_stepper.dart';
import 'package:wuselwall/features/kid/application/kid_logic.dart';
import 'package:wuselwall/features/kid/application/kid_providers.dart';
import 'package:wuselwall/features/kid/application/kid_slots.dart';
import 'package:wuselwall/features/school/application/school_providers.dart';
import 'package:wuselwall/features/school/ui/kid_school.dart';
import 'package:wuselwall/features/school/ui/kid_timetable_page.dart';

/// What this module adds to the `kid` shell's slots (ADR-024): the timetable tab, the
/// simple view's lessons of a day, the school card on a child's day, and the first
/// lesson in Wusel's greeting.
final List<Contribution<Object?>> schoolKidContributions = [
  kidTabSlot.add((
    tab: KidTab.school,
    offered: null,
    build: (actor) =>
        KidTimetablePage(key: ValueKey('school-$actor'), actor: actor!),
  )),
  // A swipe steps through the days here too; back from the first day is a swipe back
  // to the day page (specs/09 "Gestures").
  kidSimplePageSlot.add((
    tab: KidTab.school,
    offered: null,
    build: (open) => SwipeStepper(
      key: const ValueKey('kid-simple-lessons-swipe'),
      onPrevious: open.day > 0 ? () => open.onDay(open.day - 1) : open.onBack,
      onNext: open.day < open.days.length - 1
          ? () => open.onDay(open.day + 1)
          : null,
      child: KidSimpleLessons(actor: open.member.id, day: open.days[open.day]),
    ),
  )),
  // "Mein Tag": after the chores and what the child looks forward to.
  kidTodaySectionsSlot.add(
    (context, ref, day) => [
      KidSchoolSection(actor: day.actor, onOpen: () => day.open(KidTab.school)),
    ],
    order: 30,
  ),
  kidSimpleBeforeEventsSlot.add(
    (context, ref, day) => [
      KidSimpleSchool(
        actor: day.actor,
        day: day.day,
        isToday: day.isToday,
        range: day.range,
        onLessons: () => day.open(KidTab.school),
      ),
    ],
  ),
  // A day ahead with a timetable, or with something to pack, is not empty.
  kidDayBusySlot.add((ref, day) {
    final school = ref.watch(schoolWeekProvider(day.range));
    if (!school.hasValue) return null;
    final week = school.requireValue;
    return week.timetableOf(day.actor) != null ||
        week.toBringOf(day.actor, day.day).isNotEmpty;
  }),
  kidGreetingNewsSlot.add(
    (context, ref, actor) => KidGreetingNews(
      school: () {
        final today = ref.watch(kidTodayProvider);
        return ref
            .watch(schoolWeekProvider((today, kidTomorrowOf(today))))
            .value
            ?.dayOf(actor, today);
      },
    ),
  ),
];
