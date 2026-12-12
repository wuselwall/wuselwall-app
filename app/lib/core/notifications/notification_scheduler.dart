/// A kind of notification. Android lists each as a category of the app in its system
/// settings, where a person sets its sound or silences it; iOS has no such list.
class NotificationChannel {
  const NotificationChannel({
    required this.id,
    required this.name,
    this.urgent = false,
  });

  /// Stable: Android keeps what a person chose for the category under this id.
  final String id;

  /// The category's name in the system settings, in the app's language.
  final String name;

  /// Shown over what the person is doing (a banner at the top), since it is about now:
  /// an appointment that starts soon, somebody leaving for the shop.
  final bool urgent;
}

/// Local notifications the app schedules on this phone (specs/09 "Realtime and
/// notifications", Q47). A self-hosted server cannot reach the store app, so the app
/// schedules what it already knows; nothing leaves the device.
abstract class NotificationScheduler {
  /// Whether this platform can show local notifications at all. False on the web.
  bool get available;

  /// Prepares the platform and names [channels] (shown in Android's settings).
  Future<void> init({List<NotificationChannel> channels = const []});

  /// Asks the OS for permission to show notifications. Only ever called after a tap.
  /// False also when the OS did not ask at all, because it was refused before.
  Future<bool> requestPermission();

  Future<bool> permissionGranted();

  /// Whether the OS shows a scheduled notification at its minute. Android may hold one
  /// back for the better part of an hour unless the person allows "alarms and
  /// reminders" for the app; everywhere else this is true.
  Future<bool> exactAllowed();

  /// Opens the system page with that switch (Android).
  Future<void> requestExact();

  /// Opens the app's notification page in the system settings. False when the system
  /// has no such page to open.
  Future<bool> openSystemSettings();

  /// Shows a notification at [when] (local time). One with the same [id] is replaced.
  Future<void> schedule({
    required int id,
    required DateTime when,
    required String title,
    required String body,
    required NotificationChannel channel,
  });

  /// Shows a notification now: something that just happened while the app was running
  /// out of sight (somebody started shopping).
  Future<void> show({
    required int id,
    required String title,
    required String body,
    required NotificationChannel channel,
  });

  /// Removes every notification that is still to come. What the phone has shown
  /// already stays until the person has seen it.
  Future<void> cancelPending();
}

/// For the web, tests and the demo: records nothing, shows nothing.
class NoopNotificationScheduler implements NotificationScheduler {
  const NoopNotificationScheduler();

  @override
  bool get available => false;

  @override
  Future<void> init({List<NotificationChannel> channels = const []}) async {}

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<bool> permissionGranted() async => false;

  @override
  Future<bool> exactAllowed() async => true;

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
