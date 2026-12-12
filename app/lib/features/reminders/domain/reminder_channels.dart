import 'package:wuselwall/core/notifications/notification_scheduler.dart';
import 'package:wuselwall/l10n/generated/app_localizations.dart';

// The kinds of notification the core app shows, named as Einstellungen →
// Benachrichtigungen names its sections. A module names its own kind beside its
// planner or host.

/// The morning summary.
NotificationChannel dayChannel(AppLocalizations l10n) =>
    NotificationChannel(id: 'day', name: l10n.settingNotifyMorningTitle);

/// An appointment that starts soon: shown over what the person is doing.
NotificationChannel eventChannel(AppLocalizations l10n) => NotificationChannel(
  id: 'events',
  name: l10n.notifyKindEvents,
  urgent: true,
);

NotificationChannel birthdayChannel(AppLocalizations l10n) =>
    NotificationChannel(id: 'birthdays', name: l10n.notifyKindBirthdays);

/// The three above: named when the app prepares notifications, so Android lists them
/// before the first one has been shown.
List<NotificationChannel> coreChannels(AppLocalizations l10n) => [
  dayChannel(l10n),
  eventChannel(l10n),
  birthdayChannel(l10n),
];
