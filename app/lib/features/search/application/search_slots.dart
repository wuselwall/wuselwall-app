import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/home/application/home_tab.dart';

// The places where modules add to the search (ADR-024, specs/09 "Search"). The search
// page reads them with `ref.slot(...)` and names no module; a module that is off adds
// nothing, so its section is not there.

/// What a module lets the search find on the device: one section of the results.
class SearchSource {
  const SearchSource({
    required this.id,
    required this.title,
    required this.find,
  });

  /// Names the section in keys (`search-section-<id>`, `search-all-<id>`) and remembers
  /// that its rows are shown whole.
  final String id;

  /// The section's heading.
  final String Function(AppLocalizations l10n) title;

  /// The rows that answer [query] (`core/text/search.dart`), each a tile that opens what
  /// it found; empty when nothing answers. Reads the module's lists with [ref] from the
  /// page's build: a list that has not loaded, or failed to, finds nothing (its own tab
  /// says why).
  final List<Widget> Function(WidgetRef ref, String query) find;
}

/// The sections of things the app holds, after the appointments and before the settings,
/// in the order of the home's tabs.
const searchSourceSlot = ModuleSlot<SearchSource>('search.source');

/// Leaves the search for the home tab [tab], for a row that shows what it found in its
/// tab. The search lies above the home it was opened from; opened by its address alone,
/// it leads there.
void leaveSearchFor(BuildContext context, WidgetRef ref, HomeTab tab) {
  ref.read(homeTabProvider.notifier).select(tab);
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(Routes.home);
  }
}
