import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/logging/log.dart';
import 'package:wuselwall/core/money/money.dart';
import 'package:wuselwall/core/notifications/notification_scheduler_provider.dart';
import 'package:wuselwall/core/realtime/household_channel.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/pocket_money/application/allowance_reminder_planner.dart';
import 'package:wuselwall/features/pocket_money/application/pocket_money_providers.dart';
import 'package:wuselwall/features/pocket_money/data/pocket_money_repository.dart';
import 'package:wuselwall/features/pocket_money/domain/pocket_money_models.dart';
import 'package:wuselwall/features/reminders/application/reminder_providers.dart';
import 'package:wuselwall/features/settings/application/app_locale_provider.dart';
import 'package:wuselwall/features/settings/application/household_settings_providers.dart';
import 'package:wuselwall/features/today/application/today_providers.dart';
import 'package:wuselwall/features/today/domain/notice.dart';

/// The notices this host listens to: none while pocket money is off or on a server
/// without it, and none with nobody at the device, so nothing is fetched for it then.
final _moneyNoticesProvider = Provider.autoDispose<AsyncValue<List<AppNotice>>>(
  (ref) {
    if (!ref.watch(pocketMoneyOnProvider) ||
        ref.watch(actingProfileProvider) == null) {
      return const AsyncData([]);
    }
    return ref.watch(noticesProvider);
  },
);

/// Tells the person at the device what pocket money brings while the app runs (specs/31
/// "Notices"; no push, specs/14 Q47): a guardian a child's new request, a child the
/// answer to its own. A banner while the app is in front, a local notification on a
/// personal phone while it runs out of sight. The notices already there when the app
/// starts, or when another person takes the device, are not announced: the cards say
/// them. A change of the household's pocket money fetches the notices again.
class PocketMoneyHost extends ConsumerStatefulWidget {
  const PocketMoneyHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<PocketMoneyHost> createState() => _PocketMoneyHostState();
}

class _PocketMoneyHostState extends ConsumerState<PocketMoneyHost>
    with WidgetsBindingObserver {
  final _known = <String>{};
  bool _listening = false;

  bool _front =
      WidgetsBinding.instance.lifecycleState == null ||
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _front = state == AppLifecycleState.resumed;
  }

  void _onNotices(List<AppNotice> notices) {
    final money = [
      for (final n in notices)
        if (n.kind == NoticeKind.moneyRequest ||
            n.kind == NoticeKind.moneyDecided)
          n,
    ];
    if (!_listening) {
      _listening = true;
      _known.addAll(money.map((n) => n.key));
      return;
    }
    for (final notice in money) {
      if (!_known.add(notice.key)) continue;
      final words = _words(notice);
      if (words == null) continue;
      if (_front) {
        _banner(notice, words.title);
      } else {
        unawaited(_notify(notice, words));
      }
    }
  }

  /// What a notice says, in the app's language: also out of sight, without a context.
  ({String title, String body})? _words(AppNotice notice) {
    final locale = ref.read(appLocaleProvider);
    final l10n = reminderL10n(locale);
    String money(int minor, String currency) =>
        formatMoney(minor, currency: currency, locale: locale.toLanguageTag());
    switch (notice.kind) {
      case NoticeKind.moneyRequest:
        final request = MoneyRequestNotice.fromData(notice.data);
        if (request == null) return null;
        final note = request.note;
        return (
          title: l10n.pocketMoneyNotifyRequestTitle(
            notice.name,
            money(request.amountMinor, request.currency),
          ),
          body: note == null || note.isEmpty
              ? l10n.pocketMoneyNotifyRequestBody
              : l10n.pocketMoneyRequestNote(note),
        );
      case NoticeKind.moneyDecided:
        final decision = MoneyDecision.fromData(notice.data);
        if (decision == null) return null;
        final amount = money(decision.amountMinor, decision.currency);
        return (
          title: decision.approved
              ? l10n.pocketMoneyDecidedYes(notice.name, amount)
              : l10n.pocketMoneyDecidedNo(
                  notice.name,
                  amount,
                  decision.reason ?? '',
                ),
          body: l10n.pocketMoneyNotifyDecidedBody,
        );
      default:
        return null;
    }
  }

  void _banner(AppNotice notice, String text) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final l10n = context.l10n;
    final target = notice.kind == NoticeKind.moneyRequest
        ? notice.profileId
        : ref.read(actingProfileProvider);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          key: ValueKey('pocket-money-${notice.key}'),
          duration: const Duration(seconds: 10),
          persist: false,
          content: Text(text),
          action: target == null
              ? null
              : SnackBarAction(
                  label: l10n.pocketMoneyToAccount,
                  onPressed: () => unawaited(
                    ref
                        .read(routerProvider)
                        .push(Routes.pocketMoneyChild(target)),
                  ),
                ),
        ),
      );
  }

  /// A local notification on a personal phone whose person wants it: a guardian's
  /// requests come only to those the server shows them to (`notify.pocket_money_request`),
  /// a child's answers only with `notify.pocket_money_booked` on.
  Future<void> _notify(
    AppNotice notice,
    ({String title, String body}) words,
  ) async {
    final scheduler = ref.read(notificationSchedulerProvider);
    final personal =
        ref.read(deviceProvider).value?.deviceClass == DeviceClass.personal;
    if (!personal || !scheduler.available) return;
    if (notice.kind == NoticeKind.moneyDecided) {
      final entries = ref.read(householdSettingsProvider).value ?? const [];
      final on = resolveSetting(
        entries,
        'notify.pocket_money_booked',
        profileId: ref.read(actingProfileProvider),
      )?.value;
      if (on == false) return;
    }
    try {
      final l10n = reminderL10n(ref.read(appLocaleProvider));
      final channel = pocketMoneyChannel(l10n);
      await scheduler.init(channels: [channel]);
      if (!await scheduler.permissionGranted()) return;
      await scheduler.show(
        id: pocketMoneyNotificationId(notice.key),
        title: words.title,
        body: words.body,
        channel: channel,
      );
    } on Object catch (error, stack) {
      logError(
        'Pocket money notification failed',
        error: error,
        stackTrace: stack,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final householdId = ref.watch(
      deviceProvider.select((d) => d.value?.householdId),
    );
    if (householdId != null && ref.watch(pocketMoneyOnProvider)) {
      // A booking, a request or a decision on another device: the notices follow.
      ref.listen(householdInvalidationsProvider(householdId), (_, next) {
        if (next.value?.affects(pocketMoneyTopic) ?? false) {
          ref.invalidate(noticesProvider);
        }
      });
    }
    ref
      ..listen(actingProfileProvider, (_, _) {
        _listening = false;
        _known.clear();
      })
      ..listen(_moneyNoticesProvider, (_, next) {
        if (next case AsyncData(:final value) when !next.isLoading) {
          _onNotices(value);
        }
      });
    return widget.child;
  }
}

/// A notification id for a pocket money notice, in a range of its own above the
/// shopping trip's (900000 to 965535).
int pocketMoneyNotificationId(String key) => 970000 + (key.hashCode & 0xFFFF);
