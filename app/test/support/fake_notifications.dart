import 'package:wuselwall/core/notifications/notification_scheduler.dart';

export 'package:wuselwall/features/reminders/data/reminder_prompt_store.dart'
    show MemoryReminderPromptStore;

/// One notification the fake was asked to show.
typedef ScheduledNotice = ({
  int id,
  DateTime when,
  String title,
  String body,
  String channel,
});

/// In-memory local notifications. [active] is what the phone would have pending; a
/// `cancelPending` clears it and leaves [shown] alone, as the real plugin does.
class FakeNotificationScheduler implements NotificationScheduler {
  FakeNotificationScheduler({
    this.available = true,
    this.granted = true,
    this.grantOnRequest = true,
    this.exact = true,
    this.opensSettings = true,
  });

  @override
  final bool available;

  /// The OS permission as it stands; the tests flip it.
  bool granted;

  /// What the OS answers to the next request.
  bool grantOnRequest;

  /// Android's access for reminders on time.
  bool exact;

  /// Whether the system has a page of the app's notifications to open.
  bool opensSettings;

  final active = <ScheduledNotice>[];

  /// What was shown at once ([show]), in order.
  final shown = <({int id, String title, String body, String channel})>[];
  int cancelPendingCalls = 0;
  int requests = 0;
  int exactRequests = 0;
  int settingsOpened = 0;

  /// Every kind the app named, by id, with the name it gave last.
  final channels = <String, NotificationChannel>{};

  @override
  Future<void> init({List<NotificationChannel> channels = const []}) async {
    for (final channel in channels) {
      this.channels[channel.id] = channel;
    }
  }

  @override
  Future<bool> requestPermission() async {
    requests++;
    granted = grantOnRequest;
    return granted;
  }

  @override
  Future<bool> permissionGranted() async => granted;

  @override
  Future<bool> exactAllowed() async => exact;

  @override
  Future<void> requestExact() async => exactRequests++;

  @override
  Future<bool> openSystemSettings() async {
    settingsOpened++;
    return opensSettings;
  }

  @override
  Future<void> schedule({
    required int id,
    required DateTime when,
    required String title,
    required String body,
    required NotificationChannel channel,
  }) async {
    active
      ..removeWhere((n) => n.id == id)
      ..add((
        id: id,
        when: when,
        title: title,
        body: body,
        channel: channel.id,
      ));
  }

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
    required NotificationChannel channel,
  }) async {
    shown.add((id: id, title: title, body: body, channel: channel.id));
  }

  @override
  Future<void> cancelPending() async {
    cancelPendingCalls++;
    active.clear();
  }
}
