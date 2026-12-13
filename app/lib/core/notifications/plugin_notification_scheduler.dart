import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:wuselwall/core/notifications/notification_scheduler.dart';

/// Local notifications through `flutter_local_notifications` (Android and iOS).
///
/// Android shows a scheduled notification at its minute only with the "alarms and
/// reminders" access (`SCHEDULE_EXACT_ALARM`), which Android 14 and later leave off
/// until the person allows it. Without it the system may deliver up to about three
/// quarters of an hour late, so each notification is scheduled exactly where that is
/// allowed and inexactly where not ([exactAllowed] tells the settings which it is).
class PluginNotificationScheduler implements NotificationScheduler {
  PluginNotificationScheduler({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  /// The one category every notification had before they were sorted; removed.
  static const legacyChannelId = 'reminders';

  /// The status bar's icon: the launcher icon's one-colour layer. Android draws only
  /// its shape, so the launcher icon itself would be a filled square there.
  static const smallIcon = 'ic_launcher_monochrome';

  final FlutterLocalNotificationsPlugin _plugin;
  Future<void>? _ready;

  /// The answer of [exactAllowed] for the plan being scheduled; asked again for the
  /// next one, since the person can take the access away in between.
  bool? _exact;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  @override
  bool get available => true;

  @override
  Future<void> init({List<NotificationChannel> channels = const []}) async {
    _ready ??= _initialise();
    await _ready;
    final android = _android;
    if (android == null) return;
    for (final channel in channels) {
      // Creating one again only renames it: what the person chose for it stays.
      await android.createNotificationChannel(
        AndroidNotificationChannel(
          channel.id,
          channel.name,
          importance: _importance(channel),
        ),
      );
    }
  }

  Future<void> _initialise() async {
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } on Object {
      // Unknown zone name: keep the default (UTC), the reminders are then off by the
      // offset, which is still better than none.
    }
    // Permission is asked only after a tap (requestPermission), never here.
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(smallIcon),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    await _android?.deleteNotificationChannel(channelId: legacyChannelId);
  }

  @override
  Future<bool> requestPermission() async {
    await _ready;
    final android = _android;
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _ios;
    if (ios != null) {
      return await ios.requestPermissions(alert: true, sound: true) ?? false;
    }
    return false;
  }

  @override
  Future<bool> permissionGranted() async {
    await _ready;
    final android = _android;
    if (android != null) {
      return await android.areNotificationsEnabled() ?? false;
    }
    final ios = _ios;
    if (ios != null) {
      return (await ios.checkPermissions())?.isEnabled ?? false;
    }
    return false;
  }

  @override
  Future<bool> exactAllowed() async {
    await _ready;
    return _exact = await _android?.canScheduleExactNotifications() ?? true;
  }

  @override
  Future<void> requestExact() async {
    await _ready;
    _exact = null;
    await _android?.requestExactAlarmsPermission();
  }

  @override
  Future<bool> openSystemSettings() async {
    await _ready;
    return await _plugin.openAppNotificationSettings() ?? false;
  }

  @override
  Future<void> schedule({
    required int id,
    required DateTime when,
    required String title,
    required String body,
    required NotificationChannel channel,
  }) async {
    await _ready;
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when, tz.local),
      notificationDetails: _details(channel),
      // An exact notification without the access is refused, so the mode follows it.
      androidScheduleMode: _exact ?? await exactAllowed()
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
    required NotificationChannel channel,
  }) async {
    await _ready;
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _details(channel),
    );
  }

  @override
  Future<void> cancelPending() async {
    await _ready;
    _exact = null;
    await _plugin.cancelAllPendingNotifications();
  }
}

Importance _importance(NotificationChannel channel) =>
    channel.urgent ? Importance.high : Importance.defaultImportance;

NotificationDetails _details(NotificationChannel channel) =>
    NotificationDetails(
      android: AndroidNotificationDetails(
        channel.id,
        channel.name,
        importance: _importance(channel),
        priority: channel.urgent ? Priority.high : Priority.defaultPriority,
      ),
      iOS: const DarwinNotificationDetails(),
    );
