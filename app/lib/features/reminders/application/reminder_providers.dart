import 'dart:async';

import 'package:flutter/widgets.dart' show Locale, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/core/l10n/app_locale.dart';
import 'package:wuselwall/core/logging/log.dart';
import 'package:wuselwall/core/notifications/notification_scheduler.dart';
import 'package:wuselwall/core/notifications/notification_scheduler_provider.dart';
import 'package:wuselwall/features/birthdays/application/birthday_list_providers.dart';
import 'package:wuselwall/features/birthdays/application/birthday_providers.dart';
import 'package:wuselwall/features/birthdays/domain/birthday_entry.dart';
import 'package:wuselwall/features/calendar/application/calendar_providers.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/reminders/application/reminder_slots.dart';
import 'package:wuselwall/features/reminders/data/reminder_prompt_store.dart';
import 'package:wuselwall/features/reminders/domain/reminder_channels.dart';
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

  // A server older than the birthday reminder has no such setting: none is planned.
  final birthdayAt = morningTimeOf(
    resolveSetting(
      settings,
      'notify.birthday_reminder',
      profileId: actor,
    )?.value,
  );

  return planReminders(
    now: now,
    l10n: l10n,
    actor: actor,
    morningAt: morningAt,
    eventMinutes: (event?.value as num?)?.toInt(),
    occurrences: window.occurrences,
    morning: additions,
    planned: planned,
    birthdayAt: birthdayAt,
    birthdays: birthdayAt == null
        ? const []
        : await _birthdays(ref, from: from, actor: actor),
  );
});

/// The birthdays of the plan's days from [from], without [actor]'s own: the other
/// members', then the birthday list's. Without the list (no network, an older server)
/// the members' are still said.
Future<List<List<DayBirthday>>> _birthdays(
  Ref ref, {
  required DateTime from,
  required String actor,
}) async {
  final members = [
    for (final m in await ref.watch(membersProvider.future))
      if (m.id != actor) m,
  ];
  List<BirthdayEntry> listed;
  try {
    listed = await ref.watch(birthdayListProvider.future);
  } on Object {
    listed = const [];
  }
  return [
    for (var i = 0; i < planDays; i++)
      dayBirthdays(
        DateTime(from.year, from.month, from.day + i),
        members,
        listed,
      ),
  ];
}

/// Whether the OS currently lets the app show notifications.
final notificationPermissionProvider = FutureProvider.autoDispose<bool>((
  ref,
) async {
  final scheduler = ref.watch(notificationSchedulerProvider);
  if (!scheduler.available) return false;
  await scheduler.init(
    channels: coreChannels(reminderL10n(ref.read(appLocaleProvider))),
  );
  return scheduler.permissionGranted();
});

/// Where this phone stands with notifications.
enum NotificationAccess {
  /// The platform has none (the web).
  unavailable,

  /// The system shows them.
  granted,

  /// Not allowed yet, and the system can still be asked: one tap brings its prompt.
  open,

  /// The system was asked and said no, or the person switched them off there. Neither
  /// Android nor iOS asks again by itself: the way leads through the system settings.
  refused,
}

final notificationAccessProvider =
    FutureProvider.autoDispose<NotificationAccess>((ref) async {
      final scheduler = ref.watch(notificationSchedulerProvider);
      if (!scheduler.available) return NotificationAccess.unavailable;
      if (await ref.watch(notificationPermissionProvider.future)) {
        return NotificationAccess.granted;
      }
      return await ref.watch(reminderPromptStoreProvider).refused()
          ? NotificationAccess.refused
          : NotificationAccess.open;
    });

/// Whether the system shows a reminder at its minute (Android's "alarms and
/// reminders"). True wherever that is not a question.
final exactRemindersProvider = FutureProvider.autoDispose<bool>((ref) async {
  final scheduler = ref.watch(notificationSchedulerProvider);
  if (!scheduler.available) return true;
  if (!await ref.watch(notificationPermissionProvider.future)) return true;
  return scheduler.exactAllowed();
});

/// Whether this phone has reminders at all: a personal device with someone at it, on a
/// platform that can show them.
final remindersApplyProvider = Provider.autoDispose<bool>((ref) {
  final device = ref.watch(deviceProvider).value;
  return device != null &&
      device.deviceClass == DeviceClass.personal &&
      ref.watch(actingProfileProvider) != null &&
      ref.watch(notificationSchedulerProvider).available;
});

/// Whether to offer notifications by itself, once, when the person arrives at home
/// (specs/09 "Asking for notifications"): the phone has reminders, the system has not
/// been asked, and the person has neither seen the offer nor said "Brauchen wir nicht".
final notificationOfferProvider = FutureProvider.autoDispose<bool>((ref) async {
  if (!ref.watch(remindersApplyProvider)) return false;
  final access = await ref.watch(notificationAccessProvider.future);
  if (access != NotificationAccess.open) return false;
  final store = ref.watch(reminderPromptStoreProvider);
  return !await store.offered() && !await store.dismissed();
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
  return await ref.watch(reminderPromptStoreProvider).dismissed()
      ? null
      : false;
});

/// Keeps the phone's scheduled notifications in step with the plan. Read once at app
/// start; it stays alive through its listener. Each new plan replaces everything that is
/// still to come, after a short debounce; what the phone has shown already stays.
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
    // The kinds' names in the language the plan was made in.
    final channels = coreChannels(reminderL10n(ref.read(appLocaleProvider)));
    // No debounce means no timer at all (tests): apply straight away.
    if (debounce == Duration.zero) {
      unawaited(_apply(scheduler, plan, channels));
      return;
    }
    timer = Timer(debounce, () => unawaited(_apply(scheduler, plan, channels)));
  });
});

Future<void> _apply(
  NotificationScheduler scheduler,
  ReminderPlan plan,
  List<NotificationChannel> channels,
) async {
  try {
    await scheduler.init(
      channels: {
        for (final channel in channels) channel.id: channel,
        for (final reminder in plan.reminders)
          reminder.channel.id: reminder.channel,
      }.values.toList(),
    );
    // Only what is still to come: a reminder the phone showed a minute ago, or a
    // notice that somebody went shopping, must not vanish because the plan moved.
    await scheduler.cancelPending();
    if (!plan.active || !await scheduler.permissionGranted()) return;
    for (final reminder in plan.reminders) {
      await scheduler.schedule(
        id: reminder.id,
        when: reminder.when,
        title: reminder.title,
        body: reminder.body,
        channel: reminder.channel,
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

/// The person tapped "Benachrichtigungen einschalten": asks the OS, then refreshes
/// everything that depends on the answer. Returns whether the permission was granted;
/// a no is remembered, since the system will not ask again.
Future<bool> enableReminders(WidgetRef ref) async {
  final scheduler = ref.read(notificationSchedulerProvider);
  final store = ref.read(reminderPromptStoreProvider);
  await scheduler.init(
    channels: coreChannels(reminderL10n(ref.read(appLocaleProvider))),
  );
  final granted = await scheduler.requestPermission();
  if (!granted) await store.markRefused();
  refreshNotificationAccess(ref);
  return granted;
}

/// The system's answer may have changed (a tap here, or the person came back from the
/// system settings): everything that depends on it is read again.
void refreshNotificationAccess(WidgetRef ref) {
  ref
    ..invalidate(notificationPermissionProvider)
    ..invalidate(notificationAccessProvider)
    ..invalidate(exactRemindersProvider)
    ..invalidate(notificationOfferProvider)
    ..invalidate(reminderSetupProvider)
    ..invalidate(reminderPlanProvider);
}

/// Shows one notification now, so the person sees and hears what a reminder is like on
/// this phone, and that it arrives at all.
Future<void> sendTestNotification(WidgetRef ref) async {
  final scheduler = ref.read(notificationSchedulerProvider);
  final l10n = reminderL10n(ref.read(appLocaleProvider));
  final channel = eventChannel(l10n);
  await scheduler.init(channels: [channel]);
  await scheduler.show(
    id: testNotificationId,
    title: l10n.notifyTestTitle,
    body: l10n.notifyTestBody,
    channel: channel,
  );
}

/// The test's own number, beside the modules' ranges and below the planned reminders'.
const testNotificationId = 899999;

/// The row's "Brauchen wir nicht": hides it on this phone for good.
Future<void> dismissReminderCard(WidgetRef ref) async {
  await ref.read(reminderPromptStoreProvider).dismiss();
  ref
    ..invalidate(reminderSetupProvider)
    ..invalidate(notificationOfferProvider);
}
