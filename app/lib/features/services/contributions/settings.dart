import 'package:flutter/material.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/settings/application/settings_groups.dart';
import 'package:wuselwall/features/settings/application/settings_slots.dart';
import 'package:wuselwall/features/settings/ui/settings_group_page.dart';

/// What this module adds to the `settings` shell's slots (ADR-024): the way to *Wetter
/// und Karten*, under Einstellungen → Kalender & Schule.
final List<Contribution<Object?>> servicesSettingsContributions = [
  settingsTileSlot.add(
    SettingsTileContribution(
      SettingsTile.services,
      (_) => const SettingsNavTile(
        tile: SettingsTile.services,
        tileKey: 'settings-services',
        icon: Icons.cloud_queue_outlined,
        route: Routes.servicesSettings,
      ),
    ),
  ),
];
