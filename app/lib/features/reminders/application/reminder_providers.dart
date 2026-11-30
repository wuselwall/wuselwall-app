import 'dart:async';

import 'package:flutter/widgets.dart' show Locale, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/core/l10n/app_locale.dart';
import 'package:wuselwall/core/logging/log.dart';
import 'package:wuselwall/core/notifications/notification_scheduler.dart';
import 'package:wuselwall/core/notifications/notification_scheduler_provider.dart';
import 'package:wuselwall/features/calendar/application/calendar_providers.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/reminders/application/reminder_slots.dart';
import 'package:wuselwall/features/reminders/data/reminder_dismissal_store.dart';
import 'package:wuselwall/features/reminders/domain/reminder_plan.dart';
import 'package:wuselwall/features/settings/application/app_locale_provider.dart';
import 'package:wuselwall/features/settings/application/household_settings_providers.dart';
import 'package:wuselwall/l10n/generated/app_localizations.dart';

/// The strings of the reminders: the language chosen on this device, else the device
/// language, German when the app does not ship it (specs/09: German is the fallback),
/// written as the family's country writes German ([appLocaleProvider]).
AppLocalizations reminderL10n([Locale? locale]) => lookupAppLocalizations(
  locale ??
      effectiveAppLocale(
        chosen: null,
        device: WidgetsBinding.instance.platformDispatcher.locales,
      ),
);

/// How long the plan must stay unchanged before the phone reschedules (calendar edits
/// often come in bursts).
final reminderDebounceProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 800),
);

/// What the phone should show for the acting person. Nothing unless this is a personal
/// device with someone at it and the platform can show notifications. The appointments
/// are the plan's own; the modules that are on add to the morning summary
/// ([reminderMorningSlot]) and their own reminders ([reminderPlannerSlot]).
final reminderPlanProvider = FutureProvider.autoDispose<ReminderPlan>((
  ref,
) async {
  ref.watch(deviceKeyProvider);
  final device = ref.watch(deviceProvider).value;
  final actor = ref.watch(actingProfileProvider);
  final scheduler = ref.watch(notificationSchedulerProvider);
  if (device == null ||
      actor == null ||
      !scheduler.available ||
      device.deviceClass != DeviceClass.personal) {
    return ReminderPlan.none;
  }
  final mornings = ref.slot(reminderMorningSlot);
  final planners = ref.slot(reminderPlannerSlot);

  // Member settings are per person: no device in the lookup (see the settings page).
  final settings = await ref.watch(householdSettingsProvider.future);
  final morning = resolveSetting(
    settings,
    'notify.morning_summary',
    profileId: actor,
  );
  final event = resolveSetting(
    settings,
    'notify.event_reminder',
    profileId: actor,
  );

  final now = DateTime.now();
  final from = DateTime(now.year, now.month, now.day);
  // Past the planning week by the longest lead time: next week's dentist may remind
  // inside this one.
  final to = DateTime(from.year, from.month, from.day + reminderWindowDays - 1);
  final window = await ref.watch(
    occurrencesProvider((from: from, to: to)).future,
  );

  final morningAt = morningTimeOf(morning?.value);
  final l10n = reminderL10n(ref.watch(appLocaleProvider));
  final request = ReminderRequest(
    householdId: device.householdId,
    actor: actor,
    now: now,
    l10n: l10n,
    settings: settings,
    morning: morningAt != null,
  );
  final additions = [for (final plan in mornings) await plan(ref, request)];
  final planned = [for (final plan in planners) ...await plan(ref, request)];

  return planReminders(
    now: now,
    l10n: l10n,
    actor: actor,
    morningAt: morningAt,
    eventMinutes: (event?.value as num?)?.toInt(),
    occurrences: window.occurrences,
    morning: additions,
    planned: planned,
  );
});

/// Whether the OS currently lets the app show notifications.
final notificationPermissionProvider = FutureProvider.autoDispose<bool>((
  ref,
) async {
  final scheduler = ref.watch(notificationSchedulerProvider);
  if (!scheduler.available) return false;
  await scheduler.init(
    channelName: reminderL10n(ref.read(appLocaleProvider)).reminderChannelName,
  );
  return scheduler.permissionGranted();
});

/// The local setup step: true when permission is granted, false while open, null
/// when ineligible or dismissed. Granting permission keeps a completed step in progress.
final reminderSetupProvider = FutureProvider.autoDispose<bool?>((ref) async {
  ref.watch(deviceKeyProvider);
  final device = ref.watch(deviceProvider).value;
  final actor = ref.watch(actingProfileProvider);
  final scheduler = ref.watch(notificationSchedulerProvider);
  if (device == null ||
      actor == null ||
      !scheduler.available ||
      device.deviceClass != DeviceClass.personal) {
    return null;
  }
  final members = await ref.watch(membersProvider.future);
  final isGuardian =
      members.where((m) => m.id == actor).firstOrNull?.isGuardian ?? false;
  if (!isGuardian) return null;
  if (await ref.watch(notificationPermissionProvider.future)) return true;
  return await ref.watch(reminderDismissalStoreProvider).dismissed()
      ? null
      : false;
});

/// Keeps the phone's scheduled notifications in step with the plan. Read once at app
/// start; it stays alive through its listener. Each new plan replaces the whole set,
/// after a short debounce.
final reminderSyncProvider = Provider<void>((ref) {
  final scheduler = ref.read(notificationSchedulerProvider);
  final debounce = ref.read(reminderDebounceProvider);
  Timer? timer;
  ref.onDispose(() => timer?.cancel());
  ref.listen(reminderPlanProvider, (_, next) {
    final plan = switch (next) {
      AsyncData(:final value) => value,
      _ => null,
    };
    if (plan == null) return;
    timer?.cancel();
    // The channel's name in the language the plan was made in.
    final channelName = reminderL10n(ref.read(appLocaleProvider))
        .reminderChannelName;
    // No debounce means no timer at all (tests): apply straight away.
    if (debounce == Duration.zero) {
      unawaited(_apply(scheduler, plan, channelName));
      return;
    }
    timer = Timer(
      debounce,
      () => unawaited(_apply(scheduler, plan, channelName)),
    );
  });
});

Future<void> _apply(
  NotificationScheduler scheduler,
  ReminderPlan plan,
  String channelName,
) async {
  try {
    await scheduler.init(channelName: channelName);
    await scheduler.cancelAll();
    if (!plan.active || !await scheduler.permissionGranted()) return;
    var id = 0;
    for (final reminder in plan.reminders) {
      await scheduler.schedule(
        id: id++,
        when: reminder.when,
        title: reminder.title,
        body: reminder.body,
      );
    }
  } on Object catch (error, stack) {
    logError(
      'Reminders could not be scheduled',
      error: error,
      stackTrace: stack,
    );
  }
}

/// The user tapped "Erinnerungen einschalten": asks the OS, then refreshes everything
/// that depends on the answer. Returns whether the permission was granted.
Future<bool> enableReminders(WidgetRef ref) async {
  final scheduler = ref.read(notificationSchedulerProvider);
  await scheduler.init(
    channelName: reminderL10n(ref.read(appLocaleProvider)).reminderChannelName,
  );
  final granted = await scheduler.requestPermission();
  ref
    ..invalidate(notificationPermissionProvider)
    ..invalidate(reminderSetupProvider)
    ..invalidate(reminderPlanProvider);
  return granted;
}

/// The row's "Brauchen wir nicht": hides it on this phone for good.
Future<void> dismissReminderCard(WidgetRef ref) async {
  await ref.read(reminderDismissalStoreProvider).dismiss();
  ref.invalidate(reminderSetupProvider);
}
