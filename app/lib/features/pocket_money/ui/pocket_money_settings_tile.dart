import 'package:flutter/material.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/features/settings/application/settings_groups.dart';
import 'package:wuselwall/features/settings/ui/settings_group_page.dart';

/// The row of Einstellungen → Taschengeld that opens the children's accounts.
class PocketMoneySettingsTile extends StatelessWidget {
  const PocketMoneySettingsTile({super.key});

  @override
  Widget build(BuildContext context) => const SettingsNavTile(
    tile: SettingsTile.pocketMoney,
    tileKey: 'settings-pocket-money',
    icon: Icons.savings_outlined,
    route: Routes.pocketMoney,
  );
}
