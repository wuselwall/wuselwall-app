import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/settings/application/settings_groups.dart';
import 'package:wuselwall/features/settings/application/settings_slots.dart';
import 'package:wuselwall/features/shortcuts/ui/shortcuts_tile.dart';

/// What this module adds to the `settings` shell's slots (ADR-024): the way to the keys
/// for Siri and other apps, under Einstellungen → Persönlich.
final List<Contribution<Object?>> assistantsSettingsContributions = [
  settingsTileSlot.add(
    SettingsTileContribution(
      SettingsTile.shortcutKeys,
      (_) => const ShortcutsTile(),
    ),
  ),
];
