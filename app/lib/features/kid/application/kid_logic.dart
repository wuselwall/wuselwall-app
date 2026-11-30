import 'package:flutter/material.dart' show TimeOfDay;
import 'package:wuselwall/features/birthdays/domain/birthday_dates.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/identity/domain/models.dart';

/// Pure rules of the kid register. Kept apart from the widgets so they can be read and
/// tested without a tree. Nothing here compares children with each other.

/// The day at local midnight.
DateTime kidDayOf(DateTime d) => DateTime(d.year, d.month, d.day);

/// The next calendar day at local midnight (no 24 h arithmetic across a DST change).
DateTime kidTomorrowOf(DateTime d) => DateTime(d.year, d.month, d.day + 1);

/// Whether [lesson] is running at [minutesNow] (minutes since midnight).
bool kidLessonIsNow(Lesson lesson, int minutesNow) =>
    minutesOf(lesson.starts) <= minutesNow &&
    minutesNow < minutesOf(lesson.ends);

/// Today's school as one card on *Mein Tag*: from the first lesson to the last, the
/// lesson running now and how many lessons are changed (cancelled, a substitute, another
/// room, an extra one). The lessons themselves are one tap away on the timetable tab.
/// Null without a lesson.
({TimeOfDay starts, TimeOfDay ends, String? now, int changes})?
kidSchoolSummary(SchoolDay? day, int minutesNow) {
  final lessons = [
    for (final l in day?.lessons ?? const <Lesson>[])
      if (l.kind == LessonKind.lesson) l,
  ]..sort((a, b) => minutesOf(a.starts).compareTo(minutesOf(b.starts)));
  if (day == null || !day.hasSchool || lessons.isEmpty) return null;
  final ends = lessons
      .map((l) => l.ends)
      .reduce((a, b) => minutesOf(a) >= minutesOf(b) ? a : b);
  return (
    starts: lessons.first.starts,
    ends: ends,
    now: lessons
        .where(
          (l) =>
              l.status != LessonStatus.cancelled &&
              kidLessonIsNow(l, minutesNow),
        )
        .firstOrNull
        ?.subject,
    changes: lessons.where((l) => l.status != LessonStatus.normal).length,
  );
}

/// How long an appointment that is over stays on today's list (minutes).
const kidEventLingers = 60;

/// From when a day's afternoon counts (minutes since midnight): the earliest that
/// tomorrow's appointments join today's.
const kidAfternoon = 12 * 60;

/// How many minutes ago, at [minutesNow] of [day], [o] ended; null while it runs or is
/// still to come. An all-day appointment lasts the whole day, and one that goes on past
/// [day] is not over on it. Clock times are the household's, as the server sent them.
int? kidEndedAgo(Occurrence o, DateTime day, int minutesNow) {
  if (o.allDay || o.localEndDate.isAfter(kidDayOf(day))) return null;
  final ends = o.localEnds ?? o.localStarts;
  if (ends == null) return null;
  final ago = minutesNow - minutesOf(ends);
  return ago >= 0 ? ago : null;
}

/// The appointments a child attends on [day]: never presence bands, always in the
/// order all-day first, then by start time. With [minutesNow] (today's list), without
/// the ones that ended more than an hour ago: what is done makes room for what comes.
List<Occurrence> kidEventsFor(
  List<Occurrence> all,
  String actor,
  DateTime day, {
  int? minutesNow,
}) {
  final mine = [
    for (final o in all)
      if (!o.isPresence &&
          o.attendeeIds.contains(actor) &&
          o.coversDay(day) &&
          (minutesNow == null ||
              (kidEndedAgo(o, day, minutesNow) ?? 0) <= kidEventLingers))
        o,
  ];
  int key(TimeOfDay? t) => t == null ? -1 : minutesOf(t);
  mine.sort((a, b) => key(a.localStarts).compareTo(key(b.localStarts)));
  return mine;
}

/// Whether today's page looks ahead to tomorrow's appointments: in the afternoon, once
/// none of [today]'s is running or still to come. An all-day one does not hold it back.
bool kidLooksToTomorrow(List<Occurrence> today, DateTime day, int minutesNow) =>
    minutesNow >= kidAfternoon &&
    today.every((o) => o.allDay || kidEndedAgo(o, day, minutesNow) != null);

/// Where a member is on the day at [index] of the board: the presence band that covers
/// it, else their usual place (today the slot at [nowMinutes]); outside the week, their
/// most common usual place. Null when neither says anything.
({PresenceState state, String? label})? kidPresenceOf(
  WeekBoard board,
  BoardMember member,
  int? index, {
  int? nowMinutes,
}) {
  if (index != null) {
    final band = board.presenceOn(member.id, index).firstOrNull;
    if (band != null) return (state: band.state, label: band.label);
    final usual = board.usualShownOn(member.id, index, nowMinutes: nowMinutes);
    if (usual == null) return null;
    return (state: usual.place.state, label: usual.place.label);
  }
  final baseline = member.baseline;
  if (baseline != null) return (state: baseline.state, label: baseline.label);
  return null;
}

/// The one fact Wusel adds to a child's greeting (specs/25 "Where Wusel appears"):
/// the most useful thing about today, never a list.
sealed class KidFact {
  const KidFact();
}

/// It is the child's own birthday.
class KidBirthdayFact extends KidFact {
  const KidBirthdayFact();
}

/// The child earned a badge in the last two days: Wusel names it, holding up the star,
/// instead of a banner of its own under the greeting.
class KidBadgeFact extends KidFact {
  const KidBadgeFact(this.title);

  final String title;
}

/// Today is one of the family's traditions ("Pizza-Freitag").
class KidTraditionFact extends KidFact {
  const KidTraditionFact(this.title);

  final String title;
}

/// School starts with this subject; said until the first lesson begins.
class KidFirstLessonFact extends KidFact {
  const KidFirstLessonFact(this.subject);

  final String subject;
}

/// Today's warm meal.
class KidMealFact extends KidFact {
  const KidMealFact(this.slot, this.dish);

  final MealSlot slot;
  final String dish;
}

/// The nearest thing the child looks forward to, as the module that counts it down
/// tells it.
class KidCountdownFact<C extends Object> extends KidFact {
  const KidCountdownFact(this.countdown);

  final C countdown;
}

/// Lunch stops being news at two (minutes since midnight).
const _lunchOver = 14 * 60;

/// The first useful fact of a child's day, in the order of specs/25: their own
/// birthday, a new badge, today's tradition, the first lesson (until it starts), today's warm meal
/// (lunch until two), then the nearest countdown. Null when there is nothing to say.
KidFact? kidFirstFact<C extends Object>({
  required bool ownBirthday,
  required int minutesNow,
  String? newBadge,
  String? tradition,
  SchoolDay? school,
  BoardMeal? meal,
  C? countdown,
}) {
  if (ownBirthday) return const KidBirthdayFact();
  if (newBadge != null) return KidBadgeFact(newBadge);
  if (tradition != null && tradition.trim().isNotEmpty) {
    return KidTraditionFact(tradition);
  }
  if (school != null && school.hasSchool) {
    final lessons = [
      for (final l in school.lessons)
        if (l.kind == LessonKind.lesson && l.status != LessonStatus.cancelled)
          l,
    ]..sort((a, b) => minutesOf(a.starts).compareTo(minutesOf(b.starts)));
    if (lessons.isNotEmpty && minutesNow < minutesOf(lessons.first.starts)) {
      return KidFirstLessonFact(lessons.first.subject);
    }
  }
  if (meal != null &&
      meal.title != null &&
      (meal.slot == MealSlot.dinner || minutesNow < _lunchOver)) {
    return KidMealFact(meal.slot, meal.title!);
  }
  if (countdown != null) return KidCountdownFact<C>(countdown);
  return null;
}

/// Whether today is [member]'s birthday (an active member's, as the birthday list
/// counts it).
bool kidBirthdayToday(Member member, DateTime today) =>
    member.active &&
    member.birthday != null &&
    nextBirthday(member.birthday!, today) == today;
