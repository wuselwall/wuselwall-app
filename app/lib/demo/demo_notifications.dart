import 'package:wuselwall/core/notifications/notification_scheduler.dart';

/// The docs' screenshots show reminders as a phone shows them: available and, unless
/// the address says otherwise, allowed. Nothing is scheduled; the web cannot show
/// reminders.
class DemoNotificationScheduler implements NotificationScheduler {
  DemoNotificationScheduler({this.granted = true, this.exact = true});

  /// What the system answers now; a request grants it, as a person tapping "Allow".
  bool granted;

  /// Android's access for reminders on time.
  final bool exact;

  @override
  bool get available => true;

  @override
  Future<void> init({List<NotificationChannel> channels = const []}) async {}

  @override
  Future<bool> requestPermission() async => granted = true;

  @override
  Future<bool> permissionGranted() async => granted;

  @override
  Future<bool> exactAllowed() async => exact;

  @override
  Future<void> requestExact() async {}

  @override
  Future<bool> openSystemSettings() async => false;

  @override
  Future<void> schedule({
    required int id,
    required DateTime when,
    required String title,
    required String body,
    required NotificationChannel channel,
  }) async {}

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
    required NotificationChannel channel,
  }) async {}

  @override
  Future<void> cancelPending() async {}
}
