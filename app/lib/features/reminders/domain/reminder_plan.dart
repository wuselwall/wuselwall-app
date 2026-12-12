import 'package:flutter/material.dart' show TimeOfDay;
import 'package:wuselwall/core/notifications/notification_scheduler.dart';
import 'package:wuselwall/features/birthdays/domain/birthday_entry.dart';
import 'package:wuselwall/features/board/domain/week_board.dart' show parseTime;
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/calendar/domain/event_reminder.dart';
import 'package:wuselwall/features/reminders/domain/reminder_channels.dart';
import 'package:wuselwall/l10n/generated/app_localizations.dart';

/// One notification the phone will show (specs/09 "Realtime and notifications").
class Reminder {
  const Reminder({
    required this.when,
    required this.title,
    required this.body,
    required this.channel,
  });

  /// Local time the notification is shown.
  final DateTime when;
  final String title;
  final String body;

  /// The kind it is, as Android's settings list it.
  final NotificationChannel channel;

  /// The number the phone keeps it under: the same for the same reminder in every plan
  /// and after every start of the app, so a new plan replaces it instead of showing it
  /// twice. Within Android's 32 bits, and above the numbers of what the modules show at
  /// once.
  int get id {
    var hash = when.millisecondsSinceEpoch ~/ Duration.millisecondsPerMinute;
    for (final unit in title.codeUnits) {
      hash = (hash * 31 + unit) & 0x3fffffff;
    }
    return 0x40000000 | (hash & 0x3fffffff);
  }
}

/// What the phone should show for the next days. [active] is false when reminders do
/// not apply to this device at all (shared, kiosk, nobody at it): then nothing is kept.
class ReminderPlan {
  const ReminderPlan({required this.active, this.reminders = const []});

  static const none = ReminderPlan(active: false);

  final bool active;
  final List<Reminder> reminders;
}

/// What a module adds to the morning summary (specs/21, Notifications): how many of the
/// person's chores are open on each day ([choresByDay], by local date), and what waits
/// for them to approve ([waiting]), which only the next summary names.
class MorningAddition {
  const MorningAddition({this.choresByDay = const {}, this.waiting = 0});

  static const none = MorningAddition();

  final Map<DateTime, int> choresByDay;
  final int waiting;

  /// The open chores on [day].
  int choresOn(DateTime day) =>
      choresByDay[DateTime(day.year, day.month, day.day)] ?? 0;
}

/// Most notifications kept at once. iOS keeps only the 64 that come soonest, so the plan
/// stays under that and the rest is filled in on the next reschedule.
const maxReminders = 60;

/// Days ahead the plan covers, counted from today.
const planDays = 7;

/// Days of appointments the plan needs: an event's own reminder may come up to
/// [longestReminderChoice] before its start, so the events of the week after the plan
/// can already remind inside it.
final reminderWindowDays = planDays + longestReminderChoice.inDays;

/// The morning summary and the event reminders for [actor] (specs/21, Notifications),
/// computed from what the app already has: the calendar window, and what the modules
/// that are on add.
///
/// [occurrences] covers today through [reminderWindowDays]. A null [morningAt] switches
/// the summary off. [eventMinutes] is the person's lead time for every appointment, null
/// for none; an event that carries a reminder of its own (specs/05 "A reminder for one
/// event") uses that instead, whatever the person chose, and an all-day event with one
/// reminds at [allDayReminderAt]. [morning] is what the modules add to each morning
/// summary: the open chores of the day count beside the appointments, and what waits
/// for approval is named only by the next summary, since a later one would be guessing
/// (specs/16 step 10.5), and that summary comes even on an empty day. [planned] are the
/// modules' own reminders (the evening packing reminder), kept with the others.
/// [birthdays] are the birthdays of the plan's days, today first, without the person's
/// own, each said at [birthdayAt] on its day; a null [birthdayAt] switches them off.
/// Presence entries and cancelled events get no event reminder, and all-day events only
/// their own; an event counts for [actor] when it is theirs or for the whole family.
ReminderPlan planReminders({
  required DateTime now,
  required AppLocalizations l10n,
  required String actor,
  required TimeOfDay? morningAt,
  required int? eventMinutes,
  required List<Occurrence> occurrences,
  List<MorningAddition> morning = const [],
  List<Reminder> planned = const [],
  TimeOfDay? birthdayAt,
  List<List<DayBirthday>> birthdays = const [],
}) {
  final today = DateTime(now.year, now.month, now.day);
  final end = DateTime(today.year, today.month, today.day + planDays);
  final reminders = <Reminder>[];

  final mine = [
    for (final o in occurrences)
      if (_concerns(o, actor)) o,
  ];

  if (morningAt != null) {
    var approvals = morning.fold(0, (sum, m) => sum + m.waiting);
    for (var i = 0; i < planDays; i++) {
      final day = DateTime(today.year, today.month, today.day + i);
      final at = DateTime(
        day.year,
        day.month,
        day.day,
        morningAt.hour,
        morningAt.minute,
      );
      if (!at.isAfter(now)) continue;
      final dayEvents = [
        for (final o in mine)
          if (!o.localStartDate.isAfter(day) && !o.localEndDate.isBefore(day))
            o,
      ]..sort(_byStart);
      final openChores = morning.fold(0, (sum, m) => sum + m.choresOn(day));
      final waiting = approvals;
      approvals = 0;
      final busy = dayEvents.isNotEmpty || openChores > 0;
      if (!busy && waiting == 0) continue;
      final firstLine = dayEvents.isEmpty
          ? l10n.reminderMorningNoEvents
          : _firstLine(l10n, dayEvents.first);
      // "2 Freigaben warten" leads an empty day and follows the first line of a busy one.
      reminders.add(
        Reminder(
          when: at,
          title: busy
              ? _morningTitle(l10n, dayEvents.length, openChores)
              : l10n.reminderMorningApprovals(waiting),
          body: busy && waiting > 0
              ? '$firstLine · ${l10n.reminderMorningApprovals(waiting)}'
              : firstLine,
          channel: dayChannel(l10n),
        ),
      );
    }
  }

  for (final o in mine) {
    final when = _eventReminderAt(o, eventMinutes);
    if (when == null || !when.isAfter(now) || !when.isBefore(end)) continue;
    reminders.add(
      Reminder(
        when: when,
        title: o.title,
        body: _eventBody(l10n, o, when),
        channel: eventChannel(l10n),
      ),
    );
  }

  if (birthdayAt != null) {
    for (final (i, people) in birthdays.take(planDays).indexed) {
      final at = DateTime(
        today.year,
        today.month,
        today.day + i,
        birthdayAt.hour,
        birthdayAt.minute,
      );
      if (!at.isAfter(now)) continue;
      for (final person in people) {
        reminders.add(
          Reminder(
            when: at,
            title: l10n.reminderBirthdayTitle(person.name),
            body: switch (person.age) {
              final age? => l10n.countdownBirthdayTurns(person.name, age),
              null => l10n.reminderBirthdayBody,
            },
            channel: birthdayChannel(l10n),
          ),
        );
      }
    }
  }

  reminders.addAll(planned);

  reminders.sort((a, b) => a.when.compareTo(b.when));
  return ReminderPlan(
    active: true,
    reminders: reminders.take(maxReminders).toList(growable: false),
  );
}

/// When [o] reminds: at its own lead time when it has one, else at the person's
/// [general] one. Null when it does not remind at all.
DateTime? _eventReminderAt(Occurrence o, int? general) {
  final own = o.reminderMinutes;
  if (o.allDay) {
    // No clock time to count back from: whole days before, in the morning.
    if (own == null || !isWholeDays(own)) return null;
    final day = o.localStartDate;
    return DateTime(
      day.year,
      day.month,
      day.day - own ~/ Duration.minutesPerDay,
      allDayReminderAt.hour,
      allDayReminderAt.minute,
    );
  }
  final minutes = own ?? general;
  if (minutes == null || o.localStarts == null) return null;
  // Whole days are counted on the calendar, so "a day before" keeps the event's clock
  // time across a summer-time change; only the rest is counted in minutes.
  final days = minutes ~/ Duration.minutesPerDay;
  final start = o.start;
  final sameClock = days == 0
      ? start
      : DateTime(
          start.year,
          start.month,
          start.day - days,
          start.hour,
          start.minute,
        );
  return sameClock.subtract(
    Duration(minutes: minutes % Duration.minutesPerDay),
  );
}

/// "Beginnt um 08:30" on the day itself, "Morgen um 08:30" or "In 2 Tagen um 08:30"
/// when the reminder comes on an earlier day.
String _eventBody(AppLocalizations l10n, Occurrence o, DateTime when) {
  final startDay = o.allDay ? o.localStartDate : o.start;
  // Whole days between two local midnights; a summer-time change makes one of them
  // 23 or 25 hours long.
  final hours = DateTime(
    startDay.year,
    startDay.month,
    startDay.day,
  ).difference(DateTime(when.year, when.month, when.day)).inHours;
  final ahead = (hours / Duration.hoursPerDay).round();
  if (o.allDay) return l10n.reminderEventBodyAheadAllDay(ahead);
  final clock = _clock(o.localStarts!);
  return ahead <= 0
      ? l10n.reminderEventBody(clock)
      : l10n.reminderEventBodyAhead(ahead, clock);
}

bool _concerns(Occurrence o, String actor) =>
    !o.isPresence &&
    o.status != EventStatus.cancelled &&
    (o.attendeeIds.isEmpty || o.attendeeIds.contains(actor));

int _byStart(Occurrence a, Occurrence b) {
  if (a.allDay != b.allDay) return a.allDay ? -1 : 1;
  return a.start.compareTo(b.start);
}

String _morningTitle(AppLocalizations l10n, int events, int chores) {
  if (events > 0 && chores > 0) {
    return l10n.reminderMorningEventsAndTasks(events, chores);
  }
  if (events > 0) return l10n.reminderMorningEventsOnly(events);
  return l10n.reminderMorningTasksOnly(chores);
}

String _firstLine(AppLocalizations l10n, Occurrence o) => o.allDay
    ? l10n.reminderMorningAllDay(o.title)
    : l10n.reminderMorningFirst(_clock(o.localStarts!), o.title);

/// `08:30`, the form the app shows for times everywhere.
String _clock(TimeOfDay t) => clockOf(t);

/// Parses the `HH:MM` value of `notify.morning_summary`.
TimeOfDay? morningTimeOf(Object? value) =>
    value is String ? parseTime(value) : null;
