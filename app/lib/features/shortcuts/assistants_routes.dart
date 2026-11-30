import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/features/shortcuts/ui/shortcuts_page.dart';

/// The page of the keys for Siri and other apps (ADR-024): the router has it only while
/// the module is on.
final List<RouteBase> assistantsRoutes = [
  materialRoute(
    path: Routes.shortcuts,
    builder: (_, _) => const ShortcutsPage(),
  ),
];
