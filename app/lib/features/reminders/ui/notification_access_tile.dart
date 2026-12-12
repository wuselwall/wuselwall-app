import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/logging/log.dart';
import 'package:wuselwall/core/notifications/notification_scheduler_provider.dart';
import 'package:wuselwall/core/ui/snackbars.dart';
import 'package:wuselwall/features/reminders/application/reminder_providers.dart';
import 'package:wuselwall/features/reminders/ui/notification_actions.dart';

/// The first row of Einstellungen → Benachrichtigungen (specs/21 "Notifications"):
/// whether this phone may show them, and the way to change that. Allowed, it offers a
/// test and, on Android, the access that makes reminders come on time; not allowed, the
/// one button that asks the system, or after a no the steps through its settings.
class NotificationAccessTile extends ConsumerWidget {
  const NotificationAccessTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final access = ref.watch(notificationAccessProvider).value;
    if (access == null) return const SizedBox.shrink();
    if (access == NotificationAccess.unavailable) {
      return Text(l10n.reminderStatusUnavailable);
    }
    final granted = access == NotificationAccess.granted;
    final exact = ref.watch(exactRemindersProvider).value ?? true;
    return Column(
      key: const ValueKey('notification-access'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              granted
                  ? Icons.notifications_active_outlined
                  : Icons.notifications_off_outlined,
              color: granted ? context.ww.success : theme.colorScheme.error,
            ),
            const SizedBox(width: Tokens.space3),
            Expanded(
              child: Text(switch (access) {
                NotificationAccess.granted => l10n.reminderStatusOn,
                NotificationAccess.refused => l10n.notifyStatusRefused,
                _ => l10n.reminderStatusOff,
              }, style: theme.textTheme.titleSmall),
            ),
          ],
        ),
        if (access == NotificationAccess.refused) ...[
          const SizedBox(height: Tokens.space2),
          Text(notificationSteps(context)),
        ],
        if (granted && !exact) ...[
          const SizedBox(height: Tokens.space2),
          Text(l10n.notifyExactOff),
        ],
        const SizedBox(height: Tokens.space2),
        Wrap(
          spacing: Tokens.space2,
          runSpacing: Tokens.space1,
          children: [
            if (!granted)
              FilledButton(
                key: const ValueKey('notification-enable'),
                onPressed: () => unawaited(askForNotifications(context, ref)),
                child: Text(notificationActionLabel(l10n, access)),
              ),
            if (granted && !exact)
              FilledButton.tonal(
                key: const ValueKey('notification-exact'),
                onPressed: () => unawaited(
                  ref.read(notificationSchedulerProvider).requestExact(),
                ),
                child: Text(l10n.notifyExactAction),
              ),
            if (granted) ...[
              OutlinedButton(
                key: const ValueKey('notification-test'),
                onPressed: () => unawaited(_test(context, ref)),
                child: Text(l10n.notifyTestAction),
              ),
              TextButton(
                key: const ValueKey('notification-system'),
                onPressed: () =>
                    unawaited(openNotificationSettings(context, ref)),
                child: Text(l10n.notifySystemSettingsAction),
              ),
            ],
          ],
        ),
        const SizedBox(height: Tokens.space1),
        Text(l10n.reminderLocalNote, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

Future<void> _test(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  try {
    await sendTestNotification(ref);
    if (context.mounted) context.showMessage(l10n.notifyTestSent);
  } on Object catch (error, stack) {
    logError('The test notification failed', error: error, stackTrace: stack);
    if (context.mounted) context.showMessage(l10n.notifyTestFailed);
  }
}
