import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/meals/meals_module.dart';
import 'package:wuselwall/features/pocket_money/pocket_money_module.dart';
import 'package:wuselwall/features/rituals/rituals_module.dart';
import 'package:wuselwall/features/school/school_module.dart';
import 'package:wuselwall/features/services/services_module.dart';
import 'package:wuselwall/features/settings/application/household_settings_providers.dart';
import 'package:wuselwall/features/shopping/shopping_module.dart';
import 'package:wuselwall/features/shortcuts/assistants_module.dart';
import 'package:wuselwall/features/tasks/tasks_module.dart';
import 'package:wuselwall/features/trips/trips_module.dart';

/// Every module of the app (ADR-024), in the order the shells show them. This list is
/// the one place that names them: a shell reads [enabledModulesProvider] and the slots.
final familyModules = <FamilyModule>[
  schoolModule,
  tasksModule,
  mealsModule,
  shoppingModule,
  tripsModule,
  ritualsModule,
  servicesModule,
  assistantsModule,
  pocketMoneyModule,
];

/// Overridden by tests that leave a module out or add one of their own.
final familyModulesProvider = Provider<List<FamilyModule>>(
  (ref) => familyModules,
);

/// The family's switches as the server has them: module id → on. A module without an
/// entry counts as on (an older server has no switches). While the settings load, and on
/// a device that cannot read them, the map is empty, so nothing disappears and returns.
final moduleSwitchesProvider = Provider<Map<String, bool>>((ref) {
  final entries = ref.watch(householdSettingsProvider).value;
  if (entries == null) return const {};
  final switches = <String, bool>{};
  for (final entry in entries) {
    if (entry.profileId != null || entry.deviceId != null) continue;
    final id = moduleOfSwitch(entry.key);
    if (id != null) switches[id] = entry.value != false;
  }
  return switches;
});

/// The modules that are on for this family.
final enabledModulesProvider = Provider<List<FamilyModule>>(
  (ref) => enabledModules(
    ref.watch(familyModulesProvider),
    ref.watch(moduleSwitchesProvider),
    settled: ref.watch(
      householdSettingsProvider.select((s) => s.value != null),
    ),
  ),
);

/// Whether the module [id] is on. For a module's own code that outlives its screens (a
/// notification planner, a contract's provider), never for a shell: a shell reads a slot.
final moduleOnProvider = Provider.family<bool, String>(
  (ref, id) => ref.watch(enabledModulesProvider).any((m) => m.id == id),
);

/// What the enabled modules put into [slot]. Watch it from a provider or a widget:
/// `ref.watch(slotProvider(todayCardSlot))`.
final slotProvider = Provider.family<List<Object?>, ModuleSlot<Object?>>(
  (ref, slot) => slotValues<Object?>(ref.watch(enabledModulesProvider), slot),
);

/// Typed access to a slot from a provider: `ref.slot(todayCardSlot)`.
extension ModuleSlotsOfRef on Ref {
  List<T> slot<T>(ModuleSlot<T> slot) => watch(slotProvider(slot)).cast<T>();
}

/// Typed access to a slot from a widget.
extension ModuleSlotsOfWidgetRef on WidgetRef {
  List<T> slot<T>(ModuleSlot<T> slot) => watch(slotProvider(slot)).cast<T>();
}
