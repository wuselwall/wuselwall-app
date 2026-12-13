// How each screen is built and photographed, and what cannot be read from a slot: the
// modules whose group shows on the top page of Einstellungen. A module's group is not a slot but the map in `settings_groups.dart`
// (`moduleOfSettingKey`), so it is found the way the page finds it: the groups the page
// lists with every module on, against the groups it lists with one module off.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/demo/demo_repositories.dart';
import 'package:wuselwall/features/calendar/ui/event_edit_args.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/settings/application/settings_groups.dart';
import 'package:wuselwall/features/settings/application/settings_slots.dart';

import 'fakes.dart';
import 'module_matrix.dart';
import 'module_world.dart';

SettingsEnv _settingsEnv(Set<String> off) => SettingsEnv(
  entries: demoSettingCatalogue(),
  advanced: true,
  deviceClass: DeviceClass.personal,
  deviceId: 'd1',
  acting: guardianId,
  guardian: true,
  notificationsAvailable: true,
  hasServer: true,
  services: true,
  birthdayList: true,
  modulesOff: off,
  moduleTiles: {
    for (final module in familyModules)
      if (!off.contains(module.id))
        for (final c in module.contributions)
          if (c.slot.name == 'settings.tile')
            (c.value as SettingsTileContribution).tile,
  },
);

/// The modules without which the top page of Einstellungen (Advanced, a guardian on a
/// personal phone) lists fewer groups.
Set<String> derivedSettingsModules() {
  final all = visibleGroups(_settingsEnv(const {}));
  return {
    for (final module in familyModules)
      if (visibleGroups(_settingsEnv({module.id})).length != all.length)
        module.id,
  };
}

/// The modules that show on [screen]: from its slots, from the data it draws itself, and
/// for the top page of Einstellungen from the groups of its map.
Set<String> shownModules(ModuleScreen screen) => screen == settingsScreen
    ? {...derivedSettingsModules(), ...screen.data.keys}
    : derivedModules(screen);

/// Builds a screen with the family's [switches], in [locale], light or [dark].
typedef ScreenPump = Future<ProviderContainer> Function(
  WidgetTester t,
  Map<String, bool> switches,
  Locale locale,
  bool dark,
);

/// How a screen is built and what part of it a picture shows: the whole app, or [crop].
class ScreenSetup {
  const ScreenSetup(this.pump, {this.crop});

  final ScreenPump pump;

  /// The part of the app a picture shows; null for all of it.
  final Rect Function(WidgetTester t)? crop;
}

/// [size] grown by the height a default-off module's part takes while it is on
/// ([tallerWith], module id → logical pixels; module_matrix.dart's
/// `picturedAgainstTwoBackgrounds`): the pictures with it on show what the others show
/// below it, and the pictures without it keep their size.
Size _sized(
  Size size,
  Map<String, bool> switches,
  Map<String, double> taller,
) => Size(
  size.width,
  size.height +
      [
        for (final MapEntry(:key, :value) in taller.entries)
          if (switches[key] ?? false) value,
      ].fold(0.0, (a, b) => a + b),
);

ScreenPump _plain(
  Size size, {
  DeviceInfo? Function()? device,
  String? route,
  Map<String, double> tallerWith = const {},
}) => (t, switches, locale, dark) async {
  final container = await pumpWorld(
    t,
    switches: switches,
    locale: locale,
    dark: dark,
    current: device?.call(),
    size: _sized(size, switches, tallerWith),
  );
  if (route != null) await goTo(t, container, route);
  return container;
};

ScreenPump _kid(
  String who,
  Size size, {
  Map<String, double> tallerWith = const {},
}) => (t, switches, locale, dark) async {
  final container = await pumpWorld(
    t,
    switches: switches,
    locale: locale,
    dark: dark,
    current: kidTablet(),
    size: _sized(size, switches, tallerWith),
  );
  await chooseChild(t, who);
  return container;
};

/// How every screen of [moduleScreens] is built; the goldens and the proof that no
/// module outside a screen's set changes it use the same.
final screenSetups = <String, ScreenSetup>{
  'wall': ScreenSetup(_plain(const Size(1280, 800), device: wallDevice)),
  'wall_child': ScreenSetup((t, switches, locale, dark) async {
    final container = await _plain(const Size(1280, 800), device: wallDevice)(
      t,
      switches,
      locale,
      dark,
    );
    await openWallChild(t, 'Anna');
    return container;
  }),
  // Pocket money's notice on Heute, its tile on "Mein Tag", and in the simple view the
  // parent's answer and the large tile. The photos' card of memories on all three.
  'today': ScreenSetup(
    _plain(
      const Size(390, 2000),
      tallerWith: const {'pocket_money': 130, 'photos': 170},
    ),
  ),
  'kid_today': ScreenSetup(
    _kid(
      anna,
      const Size(390, 2150),
      tallerWith: const {'pocket_money': 270, 'photos': 190},
    ),
  ),
  'kid_simple': ScreenSetup(
    _kid(
      lena,
      const Size(390, 1900),
      tallerWith: const {'pocket_money': 340, 'photos': 190},
    ),
  ),
  'nav_bar': ScreenSetup(
    _plain(const Size(390, 844)),
    crop: (t) => t.getRect(find.byType(NavigationBar)),
  ),
  'nav_rail': ScreenSetup(
    _plain(const Size(1280, 900)),
    crop: (t) => t.getRect(find.byType(NavigationRail)),
  ),
  'settings': ScreenSetup(
    _plain(const Size(390, 1500), route: Routes.settings),
  ),
  'search': ScreenSetup((t, switches, locale, dark) async {
    final container = await pumpWorld(
      t,
      switches: switches,
      locale: locale,
      dark: dark,
      size: const Size(390, 1500),
    );
    await searchFor(t, 'wusel');
    return container;
  }),
  'new_event': ScreenSetup(
    _plain(const Size(390, 2200), route: Routes.eventNew),
  ),
  'event_editor': ScreenSetup(
    _plain(const Size(390, 1500), route: Routes.eventEdit),
  ),
  'event_editor_trip': ScreenSetup((t, switches, locale, dark) async {
    final container = await pumpWorld(
      t,
      switches: switches,
      locale: locale,
      dark: dark,
      size: const Size(390, 844),
    );
    await goTo(
      t,
      container,
      Routes.eventEdit,
      extra: EventEditArgs(
        eventId: 'e-sardinien',
        occurrence: calendarOccurrences().last,
      ),
    );
    return container;
  }),
};
