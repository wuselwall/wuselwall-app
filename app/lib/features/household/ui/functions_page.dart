import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ui_register.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/core/ui/snackbars.dart';
import 'package:wuselwall/features/household/application/functions_choice.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/settings/application/household_settings_providers.dart';
import 'package:wuselwall/features/settings/data/household_settings_repository.dart';
import 'package:wuselwall/features/setup/ui/busy_button_label.dart';

/// "Was soll WuselWall für euch tun?" (specs/20 "Choosing the functions"): once, after H2,
/// on the device that created the family. The modules the server has a switch for, as
/// tiles, chosen as the server has them (a new family's defaults). Continuing writes only
/// what was changed; with nothing changed it writes nothing.
class FunctionsPage extends ConsumerStatefulWidget {
  const FunctionsPage({super.key});

  /// From here on two columns of tiles.
  static const twoColumns = 600.0;

  @override
  ConsumerState<FunctionsPage> createState() => _FunctionsPageState();
}

class _FunctionsPageState extends ConsumerState<FunctionsPage> {
  /// What the founder has chosen; null until the catalogue is read.
  Set<String>? _selected;
  List<FunctionOffer> _offers = const [];
  var _busy = false;
  var _failed = false;

  void _take(List<FunctionOffer> offers) {
    if (_selected != null) return;
    _offers = offers;
    _selected = {
      for (final offer in offers)
        if (offer.on) offer.id,
    };
  }

  void _toggle(String id) {
    final l10n = context.l10n;
    final toggle = toggleFunction(
      [for (final offer in _offers) offer.module],
      _selected!,
      id,
    );
    setState(() => _selected = toggle.selected);
    final module = _offers.firstWhere((o) => o.id == id).module;
    if (toggle.alsoOff.isNotEmpty) {
      context.showMessage(
        l10n.householdFunctionsAlsoOff(
          toggle.alsoOff.length,
          _names(toggle.alsoOff),
          module.name(l10n),
        ),
      );
    } else if (toggle.alsoOn.isNotEmpty) {
      context.showMessage(
        l10n.householdFunctionsAlsoOn(
          toggle.alsoOn.length,
          module.name(l10n),
          _names(toggle.alsoOn),
        ),
      );
    }
  }

  String _names(List<FamilyModule> modules) =>
      modules.map((m) => m.name(context.l10n)).join(', ');

  Future<void> _continue() async {
    final selected = _selected;
    if (_busy || selected == null) return;
    final changes = functionChanges(_offers, selected);
    setState(() {
      _busy = true;
      _failed = false;
    });
    final repository = ref.read(householdSettingsRepositoryProvider);
    final actor = ref.read(actingProfileProvider);
    for (final MapEntry(key: id, value: on) in changes.entries) {
      final result = await repository.set(
        actor: actor,
        key: moduleSettingKey(id),
        value: on,
      );
      if (!mounted) return;
      if (result case Err(:final failure)) {
        // What was written stays written; a retry writes it again, which changes nothing.
        setState(() {
          _busy = false;
          _failed = true;
        });
        context.showFailure(failure);
        return;
      }
    }
    await _leave(changed: changes.isNotEmpty);
  }

  /// Never again on this device; the switches stay in the settings.
  Future<void> _leave({required bool changed}) async {
    await ref.read(functionsChoiceProvider.notifier).done();
    if (changed) ref.invalidate(householdSettingsProvider);
    if (mounted) context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final ww = context.ww;
    final entries = ref.watch(householdSettingsProvider).value;
    if (entries != null) {
      _take(functionOffers(ref.watch(familyModulesProvider), entries));
    }
    final selected = _selected;
    final columns = MediaQuery.sizeOf(context).width >= FunctionsPage.twoColumns
        ? 2
        : 1;
    final maxWidth = columns == 2 ? 880.0 : 560.0;

    return Scaffold(
      // The buttons stay in view below the tiles, and a message floats above them.
      bottomNavigationBar: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Tokens.space4,
                Tokens.space2,
                Tokens.space4,
                Tokens.space4,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_failed) ...[
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        l10n.householdFunctionsFailed,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                    const SizedBox(height: Tokens.space2),
                  ],
                  FilledButton(
                    key: const ValueKey('functions-continue'),
                    onPressed: _busy || selected == null ? null : _continue,
                    child: _busy
                        ? BusyButtonLabel(label: l10n.householdFunctionsSaving)
                        : Text(l10n.householdFunctionsContinue),
                  ),
                  if (_failed)
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        key: const ValueKey('functions-continue-anyway'),
                        onPressed: _busy ? null : () => _leave(changed: true),
                        child: Text(l10n.householdFunctionsContinueAnyway),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: ListView(
              padding: const EdgeInsets.all(Tokens.space4),
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.householdFunctionsTitle,
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                const SizedBox(height: Tokens.space2),
                Text(
                  l10n.householdFunctionsIntro,
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: Tokens.space4),
                if (selected == null)
                  const Padding(
                    padding: EdgeInsets.all(Tokens.space6),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else
                  _TileGrid(
                    columns: columns,
                    children: [
                      for (final offer in _offers)
                        _FunctionTile(
                          key: ValueKey('function-${offer.id}'),
                          module: offer.module,
                          selected: selected.contains(offer.id),
                          onTap: _busy ? null : () => _toggle(offer.id),
                        ),
                    ],
                  ),
                const SizedBox(height: Tokens.space4),
                Text(
                  l10n.householdFunctionsLater,
                  style: theme.textTheme.bodySmall?.copyWith(color: ww.ink2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The tiles in one column, or in rows of two of equal height.
class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.columns, required this.children});

  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    const gap = Tokens.space3;
    if (columns == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) const SizedBox(height: gap),
            child,
          ],
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var start = 0; start < children.length; start += 2) ...[
          if (start > 0) const SizedBox(height: gap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: children[start]),
                const SizedBox(width: gap),
                Expanded(
                  child: start + 1 < children.length
                      ? children[start + 1]
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// One module: its icon, name and sentence, and a tick when it is chosen. For a screen
/// reader one toggle whose label is the name and the sentence.
class _FunctionTile extends StatelessWidget {
  const _FunctionTile({
    required this.module,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final FamilyModule module;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ww = context.ww;
    final ink = selected ? scheme.onPrimaryContainer : scheme.onSurface;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(UiRegister.adult.radius),
      side: selected
          ? BorderSide(color: scheme.primary, width: 2)
          : BorderSide(color: ww.line),
    );
    return MergeSemantics(
      child: Semantics(
        toggled: selected,
        child: Material(
          color: selected ? scheme.primaryContainer : scheme.surface,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.all(Tokens.space3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExcludeSemantics(child: Icon(module.icon, color: ink)),
                    const SizedBox(width: Tokens.space3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            module.name(l10n),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: ink,
                              fontWeight: selected ? FontWeight.bold : null,
                            ),
                          ),
                          const SizedBox(height: Tokens.space1),
                          Text(
                            module.description(l10n),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: selected ? ink : ww.ink2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: Tokens.space2),
                    // The state is not colour alone: a tick or an empty ring.
                    ExcludeSemantics(
                      child: Icon(
                        selected ? Icons.check_circle : Icons.circle_outlined,
                        color: selected ? scheme.primary : scheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
