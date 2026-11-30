import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/settings/application/settings_groups.dart';

/// A row of Einstellungen that a module draws (ADR-024). The map
/// ([settingsGroupSections]) places the [tile] and decides who sees it; the module that
/// owns what the row shows draws it with [build]. While the module is off nothing draws
/// the row, so neither the page nor the search shows it.
class SettingsTileContribution {
  const SettingsTileContribution(this.tile, this.build, {this.available});

  final SettingsTile tile;
  final WidgetBuilder build;

  /// Whether this device can show the row at all, such as "the server has the feature";
  /// read while the settings are put together, so a row that cannot work is not found by
  /// the search either. Null: always.
  final bool Function(Ref ref)? available;
}

/// The rows of Einstellungen that modules draw: the shopping's learned words, the
/// rituals' own table questions, the keys of Siri and the assistants, the trips' home
/// place. Settings names none of them.
const settingsTileSlot = ModuleSlot<SettingsTileContribution>('settings.tile');

/// What a module empties on this device before the device leaves its server: what it
/// keeps on the device belongs to that server's household (the shopping's outbox).
typedef ServerLeaveStep = Future<void> Function(WidgetRef ref);

/// The steps of leaving a server. Read from every module, also from one the family
/// switched off: its stored data belongs to the old server all the same.
const serverLeaveSlot = ModuleSlot<ServerLeaveStep>('settings.serverLeave');
