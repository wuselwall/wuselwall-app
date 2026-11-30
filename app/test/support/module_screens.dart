// What cannot be read from a slot: the modules whose group shows on the top page of
// Einstellungen. A module's group is not a slot but the map in `settings_groups.dart`
// (`moduleOfSettingKey`), so it is found the way the page finds it: the groups the page
// lists with every module on, against the groups it lists with one module off.
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/demo/demo_repositories.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/settings/application/settings_groups.dart';
import 'package:wuselwall/features/settings/application/settings_slots.dart';

import 'fakes.dart';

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
