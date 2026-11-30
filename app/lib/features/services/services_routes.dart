import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/features/services/ui/services_page.dart';

/// The page of Wetter und Karten (ADR-024): the router has it only while the module is
/// on.
final List<RouteBase> servicesRoutes = [
  materialRoute(
    path: Routes.servicesSettings,
    builder: (_, _) => const ServicesPage(),
  ),
];
