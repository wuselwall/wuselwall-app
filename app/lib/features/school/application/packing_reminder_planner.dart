import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/logging/log.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/reminders/application/reminder_slots.dart';
import 'package:wuselwall/features/reminders/domain/reminder_plan.dart';
import 'package:wuselwall/features/school/application/school_providers.dart';
import 'package:wuselwall/features/school/domain/packing_reminders.dart';
import 'package:wuselwall/features/settings/application/household_settings_providers.dart';

/// The evening packing reminder (FR-7.12, `notify.packing_reminder`): nothing while the
/// person has it off, else the evening before each day of the plan with something to
/// pack.
Future<List<Reminder>> planPackingEvenings(
  Ref ref,
  ReminderRequest request,
) async {
  final packing = resolveSetting(
    request.settings,
    'notify.packing_reminder',
    profileId: request.actor,
  );
  final packingAt = morningTimeOf(packing?.value);
  if (packingAt == null) return const [];
  return planPackingReminders(
    now: request.now,
    l10n: request.l10n,
    actor: request.actor,
    packingAt: packingAt,
    packs: await _packLists(ref, request.actor, request.today),
  );
}

/// What the children pack for each day from tomorrow through the plan's last evening:
/// the lessons' equipment and the things noted for the day (specs/15), also for a child
/// without a timetable. A child's own phone covers that child, an adult's every child. A
/// server without the school's data simply gives none.
Future<List<PackList>> _packLists(Ref ref, String actor, DateTime today) async {
  final members = await ref.watch(membersProvider.future);
  final me = members.where((m) => m.id == actor).firstOrNull;
  final children = me != null && me.isChild
      ? [me]
      : members.where((m) => m.isChild && m.active).toList();
  if (children.isEmpty) return const [];
  final first = DateTime(today.year, today.month, today.day + 1);
  final last = DateTime(today.year, today.month, today.day + planDays);
  try {
    final week = await ref.watch(schoolWeekProvider((first, last)).future);
    return [
      for (
        var d = first;
        !d.isAfter(last);
        d = DateTime(d.year, d.month, d.day + 1)
      )
        for (final child in children)
          if (week.toBringOf(child.id, d) case final items
              when items.isNotEmpty)
            PackList(
              day: d,
              profileId: child.id,
              name: child.displayName,
              items: items,
            ),
    ];
  } on Object catch (error, stack) {
    logError('Packing reminders skipped', error: error, stackTrace: stack);
    return const [];
  }
}
