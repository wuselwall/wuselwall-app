import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/money/money.dart';
import 'package:wuselwall/core/notifications/notification_scheduler.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/pocket_money/application/pocket_money_providers.dart';
import 'package:wuselwall/features/pocket_money/data/pocket_money_repository.dart';
import 'package:wuselwall/features/pocket_money/domain/pocket_money_models.dart';
import 'package:wuselwall/features/reminders/application/reminder_slots.dart';
import 'package:wuselwall/features/reminders/domain/reminder_plan.dart';
import 'package:wuselwall/features/settings/application/household_settings_providers.dart';
import 'package:wuselwall/l10n/generated/app_localizations.dart';

/// When a child's phone says that the allowance has come: the morning of its day, well
/// after the server has booked it in the night (specs/31 "The allowance").
const allowanceNoticeHour = 7;
const allowanceNoticeMinute = 30;

/// The child's own allowance days in the plan's window, as reminders on its personal
/// phone (`notify.pocket_money_booked`, on): "Taschengeld ist da: CHF 5". The plan reads
/// the rule, so a paused rule, a changed day or a switched-off module plans nothing, and
/// the next plan replaces what was planned. Nothing for an adult, nothing without a rule.
Future<List<Reminder>> planAllowanceDays(
  Ref ref,
  ReminderRequest request,
) async {
  if (!ref.watch(pocketMoneyOnProvider)) return const [];
  final wanted = resolveSetting(
    request.settings,
    'notify.pocket_money_booked',
    profileId: request.actor,
  )?.value;
  if (wanted == false) return const [];
  try {
    final members = await ref.watch(membersProvider.future);
    final me = members.where((m) => m.id == request.actor).firstOrNull;
    if (me == null || !me.isChild) return const [];
    final accounts = await ref.watch(moneyAccountsProvider.future);
    final account = accounts
        .where((a) => a.profileId == request.actor && !a.wallOnly)
        .firstOrNull;
    final rule = account?.rule;
    if (account == null || rule == null) return const [];
    return allowanceReminders(
      rule: rule,
      currency: account.currency ?? 'EUR',
      now: request.now,
      title: request.l10n.pocketMoneyNotifyAllowanceTitle,
      body: (amount) => request.l10n.pocketMoneyNotifyAllowanceBody(amount),
      locale: request.l10n.localeName,
      channel: pocketMoneyChannel(request.l10n),
    );
  } on Object {
    // Without the accounts (no network) the plan keeps what it has from the others.
    return const [];
  }
}

/// The reminders of [rule]'s days from today through [planDays], each in the morning;
/// none for a time already past.
List<Reminder> allowanceReminders({
  required AllowanceRule rule,
  required String currency,
  required DateTime now,
  required String title,
  required String Function(String amount) body,
  required String locale,
  required NotificationChannel channel,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final last = DateTime(today.year, today.month, today.day + planDays);
  final amount = formatMoney(
    rule.amountMinor,
    currency: currency,
    locale: locale.replaceAll('_', '-'),
  );
  return [
    for (final day in rule.dueDays(today, last))
      if (DateTime(
            day.year,
            day.month,
            day.day,
            allowanceNoticeHour,
            allowanceNoticeMinute,
          )
          case final at when at.isAfter(now))
        Reminder(when: at, title: title, body: body(amount), channel: channel),
  ];
}

/// Pocket money's kind of notification, as Android's settings list it.
NotificationChannel pocketMoneyChannel(AppLocalizations l10n) =>
    NotificationChannel(id: 'pocket_money', name: l10n.modulePocketMoneyName);
