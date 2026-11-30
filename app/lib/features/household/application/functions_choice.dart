import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/config/config_providers.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/core/supabase/supabase_providers.dart';
import 'package:wuselwall/features/household/data/functions_choice_store.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/settings/application/household_settings_providers.dart';
import 'package:wuselwall/features/settings/domain/household_setting.dart';

// "Choosing the functions" (specs/20, ADR-024): after H1 and H2 a founder chooses once which
// modules the new family uses. Off only hides (the starter content stays), and every switch
// stays under Einstellungen → Familie → Funktionen.

/// One module the screen offers: one the app has a manifest for and the server a switch.
class FunctionOffer {
  const FunctionOffer({
    required this.module,
    required this.on,
    required this.defaultOn,
  });

  final FamilyModule module;

  /// What the server has now: for a family just created, its default.
  final bool on;

  /// The catalogue's default for `module.<id>`.
  final bool defaultOn;

  String get id => module.id;
}

/// Whether [entry] is the household row of a module's switch.
bool isModuleSwitch(SettingEntry entry) =>
    entry.profileId == null &&
    entry.deviceId == null &&
    entry.type == SettingType.boolean &&
    moduleOfSwitch(entry.key) != null;

/// The modules of [all] whose switch is in the server's catalogue [entries], in the order
/// of [all]. A module the server has no switch for is not offered, and neither is a switch
/// the app has no manifest for. Empty for a server older than the switches.
List<FunctionOffer> functionOffers(
  List<FamilyModule> all,
  Iterable<SettingEntry> entries,
) {
  final switches = {
    for (final entry in entries)
      if (isModuleSwitch(entry)) moduleOfSwitch(entry.key)!: entry,
  };
  return [
    for (final module in all)
      if (switches[module.id] case final entry?)
        FunctionOffer(
          module: module,
          on: entry.value != false,
          defaultOn: entry.defaultValue != false,
        ),
  ];
}

/// The result of one tap on a module: the new selection and what else changed with it.
class FunctionToggle {
  const FunctionToggle({
    required this.selected,
    this.alsoOff = const [],
    this.alsoOn = const [],
  });

  final Set<String> selected;

  /// Modules that needed the one switched off and went off with it, in list order.
  final List<FamilyModule> alsoOff;

  /// Modules the one switched on needs, switched on with it, in list order.
  final List<FamilyModule> alsoOn;
}

/// Toggles [id] in [selected] among the [offered] modules, keeping `requires` whole: off
/// takes every module that needs it along (however deep), on brings everything it needs.
/// A requirement the screen does not offer is left alone: the server has no switch for it.
FunctionToggle toggleFunction(
  List<FamilyModule> offered,
  Set<String> selected,
  String id,
) {
  final next = {...selected};
  if (next.remove(id)) {
    final off = <String>{id};
    var grew = true;
    while (grew) {
      grew = false;
      for (final module in offered) {
        if (next.contains(module.id) && module.requires.any(off.contains)) {
          next.remove(module.id);
          off.add(module.id);
          grew = true;
        }
      }
    }
    return FunctionToggle(
      selected: next,
      alsoOff: [
        for (final module in offered)
          if (module.id != id && off.contains(module.id)) module,
      ],
    );
  }
  final byId = {for (final module in offered) module.id: module};
  final on = <String>{};
  void add(String other) {
    if (!byId.containsKey(other) || !next.add(other)) return;
    on.add(other);
    byId[other]!.requires.forEach(add);
  }

  add(id);
  return FunctionToggle(
    selected: next,
    alsoOn: [
      for (final module in offered)
        if (module.id != id && on.contains(module.id)) module,
    ],
  );
}

/// The switches to write: module id → on, only where [selected] differs from what the
/// server has (for a new family, the defaults). Empty when nothing was changed.
Map<String, bool> functionChanges(
  List<FunctionOffer> offers,
  Set<String> selected,
) => {
  for (final offer in offers)
    if (selected.contains(offer.id) != offer.on)
      offer.id: selected.contains(offer.id),
};

/// Whether this device still owes the choice: true from H1's success until the screen is
/// passed, remembered per server and account ([FunctionsChoiceStore]), so a restart before
/// it shows it again and one after it never does.
class FunctionsChoiceNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final user = ref.watch(sessionUserIdProvider);
    if (user == null) return false;
    final server = ref.watch(appConfigProvider).supabaseUrl;
    final owed = await ref
        .watch(functionsChoiceStoreProvider)
        .isOwed(server, user);
    if (owed) {
      // A server older than the switches never asks: once its catalogue says so, the mark
      // goes, so an update of that server later does not ask an existing family.
      ref.listen(householdSettingsProvider, (_, next) {
        final entries = next.value;
        if (entries != null && !entries.any(isModuleSwitch)) {
          scheduleMicrotask(() => unawaited(done()));
        }
      }, fireImmediately: true);
    }
    return owed;
  }

  /// H1 created a family on this device.
  Future<void> owe() async {
    final user = ref.read(sessionUserIdProvider);
    if (user == null) return;
    state = const AsyncData(true);
    await ref
        .read(functionsChoiceStoreProvider)
        .owe(ref.read(appConfigProvider).supabaseUrl, user);
  }

  /// The screen was passed (or has nothing to ask): never again for this account here.
  Future<void> done() async {
    state = const AsyncData(false);
    final user = ref.read(sessionUserIdProvider);
    if (user == null) return;
    await ref
        .read(functionsChoiceStoreProvider)
        .clear(ref.read(appConfigProvider).supabaseUrl, user);
  }
}

final functionsChoiceProvider =
    AsyncNotifierProvider<FunctionsChoiceNotifier, bool>(
      FunctionsChoiceNotifier.new,
    );

/// Whether the router shows the choice now: owed on this device, a personal device in its
/// family, and the server's catalogue has the switches. False while the catalogue loads,
/// and for a family that existed, an invited member and a paired device, which never owe it.
final functionsChoiceOwedProvider = Provider<bool>((ref) {
  if (ref.watch(functionsChoiceProvider).value != true) return false;
  final device = ref.watch(deviceProvider).value;
  if (device == null || device.deviceClass != DeviceClass.personal) {
    return false;
  }
  final entries = ref.watch(householdSettingsProvider).value;
  return entries != null && entries.any(isModuleSwitch);
});
