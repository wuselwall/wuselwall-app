import 'package:flutter/material.dart' show TimeOfDay;
import 'package:wuselwall/core/notifications/notification_scheduler.dart';
import 'package:wuselwall/features/reminders/domain/reminder_plan.dart';
import 'package:wuselwall/l10n/generated/app_localizations.dart';

/// What one child is to pack for a day: the equipment of that day's lessons (FR-7.12, the
/// projection's `equipment`, already empty when the household switched the hint off),
/// then the things a person noted for the day (FR-7.15).
class PackList {
  const PackList({
    required this.day,
    required this.profileId,
    required this.name,
    required this.items,
  });

  /// The day the things are for.
  final DateTime day;
  final String profileId;
  final String name;
  final List<String> items;
}

/// The evening "Für morgen einpacken" for [actor] (`notify.packing_reminder`, at
/// [packingAt]; a null switches it off): on the evening before each day of [packs] that
/// has something to pack, inside the plan's [planDays] from [now]. A child's own phone
/// lists the things; a parent's names each child.
List<Reminder> planPackingReminders({
  required DateTime now,
  required AppLocalizations l10n,
  required String actor,
  required TimeOfDay? packingAt,
  required List<PackList> packs,
}) {
  if (packingAt == null) return const [];
  final today = DateTime(now.year, now.month, now.day);
  final end = DateTime(today.year, today.month, today.day + planDays);
  final byDay = <DateTime, List<PackList>>{};
  for (final p in packs) {
    if (p.items.isEmpty) continue;
    final day = DateTime(p.day.year, p.day.month, p.day.day);
    (byDay[day] ??= []).add(p);
  }
  return [
    for (final MapEntry(key: day, value: lists) in byDay.entries)
      if (DateTime(
            day.year,
            day.month,
            day.day - 1,
            packingAt.hour,
            packingAt.minute,
          )
          case final at when at.isAfter(now) && at.isBefore(end))
        Reminder(
          when: at,
          channel: schoolChannel(l10n),
          title: l10n.reminderPackTitle,
          body: lists.length == 1 && lists.single.profileId == actor
              ? lists.single.items.join(', ')
              : lists
                    .map(
                      (p) => l10n.reminderPackChild(p.name, p.items.join(', ')),
                    )
                    .join(' · '),
        ),
  ];
}

/// The school's kind of notification, as Android's settings list it.
NotificationChannel schoolChannel(AppLocalizations l10n) =>
    NotificationChannel(id: 'school', name: l10n.notifyKindSchool);
