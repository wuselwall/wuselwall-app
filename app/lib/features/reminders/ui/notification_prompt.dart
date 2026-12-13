import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/appearance.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/reminders/application/reminder_providers.dart';
import 'package:wuselwall/features/reminders/data/reminder_prompt_store.dart';
import 'package:wuselwall/features/reminders/ui/notification_actions.dart';

/// Offers notifications once, when a person arrives at home on their own phone
/// (specs/09 "Asking for notifications"): a sheet that says what would come, and the
/// system's prompt only after its button. Without it a phone that never met the
/// getting-started row was never asked, and showed nothing.
///
/// Not on the arrival that offers the colours (specs/20 "The first look"): one question
/// at a time, so a new phone is asked the next time the app is opened.
class NotificationPrompt extends ConsumerStatefulWidget {
  const NotificationPrompt({
    required this.child,
    this.afterLooks = true,
    super.key,
  });

  final Widget child;

  /// Whether the offer waits for a start of the app after the one that offered the
  /// colours. False where the colours are never offered (the kid register).
  final bool afterLooks;

  @override
  ConsumerState<NotificationPrompt> createState() => _NotificationPromptState();
}

class _NotificationPromptState extends ConsumerState<NotificationPrompt> {
  /// Whether the colours had been offered before this start of the app; null until
  /// that is known.
  bool? _looksSettled;
  var _offered = false;

  void _offer() {
    if (widget.afterLooks) {
      final looks = ref.read(looksProvider).value;
      if (looks == null) return;
      _looksSettled ??= looks.asked;
      if (_looksSettled != true) return;
    }
    if (_offered) return;
    if (ref.read(notificationOfferProvider).value != true) return;
    _offered = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      // Offered once, whether the sheet is answered, swiped away or interrupted.
      await ref.read(reminderPromptStoreProvider).markOffered();
      if (!mounted) return;
      ref.invalidate(notificationOfferProvider);
      final wanted = await showNotificationSheet(context);
      // The home page asks, not the sheet: it is still there when the system answers.
      if (wanted && mounted) await askForNotifications(context, ref);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..watch(looksProvider)
      ..watch(notificationOfferProvider);
    _offer();
    return widget.child;
  }
}

/// The sheet itself: what would come, "Benachrichtigungen einschalten" and "Nicht
/// jetzt". True when the person wants them; the caller then asks the system.
Future<bool> showNotificationSheet(BuildContext context) async =>
    await showModalBottomSheet<bool>(
      context: Navigator.of(context).context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const _NotificationSheet(),
    ) ??
    false;

class _NotificationSheet extends StatelessWidget {
  const _NotificationSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      key: const ValueKey('notification-prompt'),
      padding: const EdgeInsets.fromLTRB(
        Tokens.space4,
        0,
        Tokens.space4,
        Tokens.space4,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.notifications_active_outlined,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: Tokens.space2),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(l10n.notifyPromptTitle, style: text.titleLarge),
                ),
              ),
            ],
          ),
          const SizedBox(height: Tokens.space2),
          Text(l10n.notifyPromptBody, style: text.bodyLarge),
          const SizedBox(height: Tokens.space2),
          Text(
            l10n.notifyPromptWhere,
            style: text.bodyMedium?.copyWith(color: context.ww.ink2),
          ),
          const SizedBox(height: Tokens.space4),
          // One under the other: the German button is as wide as a phone, so a row would wrap.
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const ValueKey('notification-prompt-allow'),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.reminderEnableAction),
            ),
          ),
          const SizedBox(height: Tokens.space1),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              key: const ValueKey('notification-prompt-later'),
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.notifyPromptLater),
            ),
          ),
        ],
      ),
    );
  }
}
