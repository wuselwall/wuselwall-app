import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/notifications/notification_scheduler_provider.dart';
import 'package:wuselwall/core/ui/snackbars.dart';
import 'package:wuselwall/features/reminders/application/reminder_providers.dart';

/// What a tap on "Benachrichtigungen einschalten" does, wherever the button stands
/// (specs/09 "Asking for notifications"). While the system can still be asked, its
/// prompt comes; a no ends in one line that leads to the system settings. Once it has
/// said no it does not ask again, so the tap opens the app's page there.
Future<void> askForNotifications(BuildContext context, WidgetRef ref) async {
  final access = await ref.read(notificationAccessProvider.future);
  if (!context.mounted) return;
  if (access == NotificationAccess.refused) {
    await openNotificationSettings(context, ref);
    return;
  }
  final granted = await enableReminders(ref);
  if (!context.mounted || granted) return;
  final l10n = context.l10n;
  context.showMessageWithAction(
    l10n.reminderDeniedNote,
    actionLabel: l10n.notifySystemSettingsShort,
    onAction: () =>
        ref.read(notificationSchedulerProvider).openSystemSettings(),
  );
}

/// Opens the app's notification page in the system settings; where the system has no
/// such page to open, says where it is.
Future<void> openNotificationSettings(
  BuildContext context,
  WidgetRef ref,
) async {
  final steps = notificationSteps(context);
  final opened = await ref
      .read(notificationSchedulerProvider)
      .openSystemSettings();
  if (!opened && context.mounted) context.showMessage(steps);
}

/// Where the switch is in this phone's system settings, in the words that system uses.
String notificationSteps(BuildContext context) =>
    Theme.of(context).platform == TargetPlatform.iOS
    ? context.l10n.notifyStepsIos
    : context.l10n.notifyStepsAndroid;

/// The button's words for [access]: asking while that is possible, the system settings
/// after a no.
String notificationActionLabel(
  AppLocalizations l10n,
  NotificationAccess access,
) => access == NotificationAccess.refused
    ? l10n.notifySystemSettingsAction
    : l10n.reminderEnableAction;
