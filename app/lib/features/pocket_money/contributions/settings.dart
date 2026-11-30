import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/pocket_money/data/pocket_money_repository.dart';
import 'package:wuselwall/features/pocket_money/ui/pocket_money_settings_tile.dart';
import 'package:wuselwall/features/settings/application/settings_groups.dart';
import 'package:wuselwall/features/settings/application/settings_slots.dart';

/// What pocket money adds to the `settings` shell's slots (ADR-024): the row of its own
/// group that opens the children's accounts, only where the server keeps them.
final List<Contribution<Object?>> pocketMoneySettingsContributions = [
  settingsTileSlot.add(
    SettingsTileContribution(
      SettingsTile.pocketMoney,
      (_) => const PocketMoneySettingsTile(),
      available: (ref) => ref.watch(pocketMoneyOnProvider),
    ),
  ),
];
