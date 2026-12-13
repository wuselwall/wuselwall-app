import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/reminders/application/reminder_providers.dart';
import 'package:wuselwall/features/reminders/ui/notification_actions.dart';

/// Said where a person chooses a reminder while their phone may not show any (an
/// event's "Erinnerung vorher"): the choice would otherwise be saved and nothing would
/// ever come, without a word. Nothing on a device that has no reminders anyway, or
/// where they are allowed.
class NotificationOffHint extends ConsumerWidget {
  const NotificationOffHint({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(remindersApplyProvider)) return const SizedBox.shrink();
    final access = ref.watch(notificationAccessProvider).value;
    if (access != NotificationAccess.open &&
        access != NotificationAccess.refused) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('notification-off-hint'),
      padding: const EdgeInsets.only(top: Tokens.space2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.notifications_off_outlined,
                color: theme.colorScheme.error,
              ),
              const SizedBox(width: Tokens.space2),
              Expanded(child: Text(l10n.notifyOffHint)),
            ],
          ),
          TextButton(
            onPressed: () => unawaited(askForNotifications(context, ref)),
            child: Text(notificationActionLabel(l10n, access!)),
          ),
        ],
      ),
    );
  }
}
