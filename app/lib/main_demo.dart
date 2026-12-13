// Entry point for the user documentation's screenshots, never part of a release:
//   flutter build web -t lib/main_demo.dart
// The app runs on in-memory data (lib/demo). The scenario comes from the URL:
//   ?scenario=setup | newfamily | adult | kid | kiosk   (default adult)
//   ?scenario=noschool   adult, with no school yet
//   ?scenario=kidshopping   kid, with the family's shopping list for children switched on
//   ?scenario=tablet    the tablet for everyone: the adult register, tap to switch
//   &kidshopping=on&kidcalendar=off   the family's two switches for children
//   &daughterturns=13   the daughter is no longer under twelve (no simple view)
//   &pocketmoney=on    pocket money switched on, with the children's accounts (specs/31)
//   &photos=on         the photos switched on, with a connected (painted) library, memories
//                      for today and a trip the family is just back from (specs/32):
//                      #/settings/photos, #/photos/view, #/trips/trip-ticino
//   &slideshow=1       with photos=on on the wall (scenario=kiosk) or the tablet's family
//                      display: the slideshow is up at once, not after the idle minutes
//   ?scenario=server   the store app's first question: which server (ADR-018)
//   &still=1           nothing moves and Wusel's words are fixed, for screenshots
//   &light=sonnig&dark=kakao   the device's colour themes (specs/17 "Themes")
//   &notifications=ask | off | late   the phone's notifications: not asked yet, refused,
//                      or allowed but held back by Android (default: allowed)
// On a device: --dart-define=DEMO_NOTIFICATIONS=device uses the phone's own notifications.
//   &firstlook=1       the themes are still to be offered: the sheet of the first arrival
//   &functions=1       the family was just created here: the choice of its functions first
//   #/school/timetable-setup?child=p-son   the guided timetable setup (issue #388); its
//                      photo or PDF way reads a kindergarten's sheet (demo_scan.dart)
// On a device (no URL): flutter run -t lib/main_demo.dart --dart-define=DEMO_SCENARIO=kid
// Language and light/dark follow the browser, as on a real device.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:wuselwall/app/app.dart';
import 'package:wuselwall/app/bootstrap.dart';
import 'package:wuselwall/app/licenses.dart';
import 'package:wuselwall/app/link_source.dart';
import 'package:wuselwall/app/theme/appearance.dart';
import 'package:wuselwall/app/theme/palette.dart';
import 'package:wuselwall/core/files/opened_file.dart';
import 'package:wuselwall/core/notifications/notification_scheduler_provider.dart';
import 'package:wuselwall/core/notifications/plugin_notification_scheduler.dart';
import 'package:wuselwall/core/ui/motion.dart';
import 'package:wuselwall/core/wusel/wusel_tilt.dart';
import 'package:wuselwall/demo/demo_data.dart';
import 'package:wuselwall/demo/demo_notifications.dart';
import 'package:wuselwall/demo/demo_overrides.dart';
import 'package:wuselwall/features/reminders/data/reminder_prompt_store.dart';
import 'package:wuselwall/features/setup/ui/server_choice_page.dart';

const _scenarioDefine = String.fromEnvironment('DEMO_SCENARIO');
const _notificationsDefine = String.fromEnvironment('DEMO_NOTIFICATIONS');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  // On Android and iOS there is no URL: `--dart-define=DEMO_SCENARIO=kid` instead.
  final scenario =
      Uri.base.queryParameters['scenario'] ??
      (_scenarioDefine.isEmpty ? 'adult' : _scenarioDefine);
  // Screenshots hold still: no animation, and Wusel always says the same (motion.dart).
  StillMode.enabled = Uri.base.queryParameters['still'] == '1';
  // On a phone or tablet the demo leans Wusel with the device, as the app does.
  WuselTilt.available =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  DemoData.daughterTurns =
      int.tryParse(Uri.base.queryParameters['daughterturns'] ?? '') ??
      DemoData.daughterTurns;

  if (scenario == 'server') {
    runApp(
      BootstrapShell(
        child: ServerChoicePage(
          canScan: true,
          onAddress: (_) async => ServerProblem.unreachable,
          onDemo: () {},
        ),
      ),
    );
    return;
  }

  // The demo has no bootstrap, so it takes a calendar file the device opens it with
  // itself: "Open in WuselWall" can be tried without a server (specs/05).
  openedLinks()?.listen((raw) {
    if (isFileLink(raw)) openedFile.value = raw;
  });

  runApp(
    ProviderScope(
      overrides: [
        ...demoOverrides(
          scenario: scenario,
          kidShopping: _switch('kidshopping'),
          kidCalendar: _switch('kidcalendar'),
          pocketMoney: _switch('pocketmoney'),
          photos: _switch('photos'),
          slideshow: Uri.base.queryParameters['slideshow'] == '1',
          functionsOwed: Uri.base.queryParameters['functions'] == '1',
          appearance: _appearance(),
        ),
        ..._notifications(),
      ],
      child: const WuselWallApp(),
    ),
  );
}

/// The demo's phone and its notifications (`&notifications=`): allowed unless the
/// address says `ask` (not asked yet: the offer comes on arrival), `off` (refused: the
/// way leads through the system settings) or `late` (allowed, but Android holds
/// reminders back).
List<Override> _notifications() {
  // On a phone or an emulator the demo can use the system's own notifications, to try
  // the permission, the system settings and a reminder that really arrives without a
  // server: `--dart-define=DEMO_NOTIFICATIONS=device`.
  if (_notificationsDefine == 'device' && !kIsWeb) {
    return [
      notificationSchedulerProvider.overrideWithValue(
        PluginNotificationScheduler(),
      ),
      reminderPromptStoreProvider.overrideWithValue(
        MemoryReminderPromptStore(),
      ),
    ];
  }
  final state = Uri.base.queryParameters['notifications'];
  return [
    notificationSchedulerProvider.overrideWithValue(
      DemoNotificationScheduler(
        granted: state != 'ask' && state != 'off',
        exact: state != 'late',
      ),
    ),
    reminderPromptStoreProvider.overrideWithValue(
      MemoryReminderPromptStore(isRefused: state == 'off'),
    ),
  ];
}

/// The demo's appearance: the standard themes, already offered, unless the URL says
/// otherwise.
MemoryAppearanceStore _appearance() {
  final query = Uri.base.queryParameters;
  return MemoryAppearanceStore(
    ThemeMode.system,
    Looks(
      light: Look.named(query['light'], Shade.light) ?? Look.frisch,
      dark: Look.named(query['dark'], Shade.dark) ?? Look.blaueStunde,
      asked: query['firstlook'] != '1',
    ),
  );
}

/// One of the family's switches from the URL (`on` or `off`); null leaves the
/// scenario's own.
bool? _switch(String name) => switch (Uri.base.queryParameters[name]) {
  'on' => true,
  'off' => false,
  _ => null,
};
