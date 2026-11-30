import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/settings/application/settings_groups.dart';
import 'package:wuselwall/features/settings/application/settings_slots.dart';
import 'package:wuselwall/features/trips/application/trip_providers.dart';
import 'package:wuselwall/features/trips/ui/trip_home_tile.dart';

/// What this module adds to the `settings` shell's slots (ADR-024): the home place
/// under Einstellungen → Familie, so it can be set without Wetter und Karten. Only where
/// the server has the trips.
final List<Contribution<Object?>> tripsSettingsContributions = [
  settingsTileSlot.add(
    SettingsTileContribution(
      SettingsTile.tripHome,
      (_) => const TripHomeTile(),
      available: (ref) => ref.watch(tripsOnProvider),
    ),
  ),
];
