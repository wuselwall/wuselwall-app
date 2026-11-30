import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/core/l10n/l10n.dart';

/// A place where modules add to a shell (ADR-024): a tab of the adult home, a card on
/// Today, a zone of the wall. The shell that shows it declares the slot and the type of
/// what goes in; it reads the slot and never names a module.
class ModuleSlot<T> {
  const ModuleSlot(this.name);

  /// For logs and tests, such as `home.section`.
  final String name;

  /// What a module puts into this slot. [order] places it among the others: lower first,
  /// ties in the order of the module list.
  Contribution<T> add(T value, {int order = 0}) =>
      Contribution<T>(this, value, order);
}

/// One thing one module puts into one slot.
class Contribution<T> {
  const Contribution(this.slot, this.value, this.order);

  final ModuleSlot<T> slot;
  final T value;
  final int order;
}

/// A feature a family can switch off (ADR-024). The manifest is everything the rest of
/// the app knows about it: what it is called, which modules it needs, and what it adds to
/// the shells. A module that is off contributes nothing.
class FamilyModule {
  const FamilyModule({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    this.requires = const {},
    this.uses = const {},
    this.routes = const [],
    this.contributions = const [],
    this.onWithoutSwitch = true,
  });

  /// The id the server knows it by: the setting `module.<id>` switches it.
  final String id;

  /// Its name and one sentence about it, for the switch.
  final String Function(AppLocalizations l10n) name;
  final String Function(AppLocalizations l10n) description;
  final IconData icon;

  /// Modules that must be on for this one to be on.
  final Set<String> requires;

  /// Modules this one works with when they are on, through their contracts.
  final Set<String> uses;

  /// Its pages, reachable only while it is on.
  final List<RouteBase> routes;

  final List<Contribution<Object?>> contributions;

  /// Whether it counts as on when the family's settings have loaded without its switch,
  /// as from a server older than the switch. True for the modules every server had before
  /// the switches; false for a module that starts off and that an older server does not
  /// have at all (pocket money), so that none of its pages, rows or slots exists there.
  /// While the settings load every module counts as on, so that a link opened at the start
  /// reaches its page; the module's own code waits for the settings before it shows
  /// anything.
  final bool onWithoutSwitch;

  /// The setting that switches it.
  String get settingKey => moduleSettingKey(id);
}

String moduleSettingKey(String id) => 'module.$id';

/// The module a setting key belongs to (`module.tasks` → `tasks`), or null.
String? moduleOfSwitch(String key) =>
    key.startsWith('module.') ? key.substring('module.'.length) : null;

/// The modules of [all] that are on: switched on (once the switches are [settled], a
/// missing switch counts as [FamilyModule.onWithoutSwitch], on for the modules older than
/// the switches; before, as on) and with everything they require on as well.
List<FamilyModule> enabledModules(
  List<FamilyModule> all,
  Map<String, bool> switches, {
  bool settled = true,
}) {
  final byId = {for (final module in all) module.id: module};
  final known = <String, bool>{};
  bool on(String id, Set<String> seen) {
    if (known[id] case final value?) return value;
    final module = byId[id];
    if (module == null || !seen.add(id)) return false;
    final value =
        (switches[id] ?? (module.onWithoutSwitch || !settled)) &&
        module.requires.every((other) => on(other, seen));
    return known[id] = value;
  }

  return [
    for (final module in all)
      if (on(module.id, {})) module,
  ];
}

/// What [modules] put into [slot], in order.
List<T> slotValues<T>(List<FamilyModule> modules, ModuleSlot<T> slot) {
  final found = <Contribution<Object?>>[
    for (final module in modules)
      for (final contribution in module.contributions)
        if (identical(contribution.slot, slot)) contribution,
  ];
  // A stable sort: equal orders keep the order of the module list.
  final indexed = [for (var i = 0; i < found.length; i++) (i, found[i])]
    ..sort((a, b) {
      final byOrder = a.$2.order.compareTo(b.$2.order);
      return byOrder != 0 ? byOrder : a.$1.compareTo(b.$1);
    });
  return [for (final (_, contribution) in indexed) contribution.value as T];
}
