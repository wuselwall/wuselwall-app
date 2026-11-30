import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/features/shopping/ui/shopping_history_page.dart';
import 'package:wuselwall/features/shopping/ui/shopping_list_edit_page.dart';
import 'package:wuselwall/features/shopping/ui/shopping_trip_page.dart';

/// The pages of Einkaufen (ADR-024): the router has them only while the module is on.
final List<RouteBase> shoppingRoutes = [
  materialRoute(
    path: Routes.shoppingListEdit,
    builder: (_, state) => ShoppingListEditPage(listId: state.extra! as String),
  ),
  materialRoute(
    path: Routes.shoppingHistory,
    builder: (_, _) => const ShoppingHistoryPage(),
  ),
  materialRoute(
    path: Routes.shoppingTrip,
    builder: (_, _) => const ShoppingTripPage(),
  ),
];
