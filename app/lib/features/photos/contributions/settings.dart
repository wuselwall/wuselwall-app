import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/photos/application/photo_providers.dart';
import 'package:wuselwall/features/photos/ui/photo_sources_tile.dart';
import 'package:wuselwall/features/settings/application/settings_groups.dart';
import 'package:wuselwall/features/settings/application/settings_slots.dart';

/// What the photos add to the `settings` shell's slots (ADR-024, specs/32): the family's
/// photo source, the first row of the module's own group, above its four settings.
/// Only where the server has photo sources.
final List<Contribution<Object?>> photosSettingsContributions = [
  settingsTileSlot.add(
    SettingsTileContribution(
      SettingsTile.photoSource,
      (_) => const PhotoSourcesTile(),
      available: (ref) => ref.watch(photosOnProvider),
    ),
  ),
];
