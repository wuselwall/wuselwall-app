import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/features/pocket_money/ui/money_account_page.dart';
import 'package:wuselwall/features/pocket_money/ui/pocket_money_page.dart';

/// The pages of pocket money (ADR-024, specs/31): the router has them only while the
/// module is on.
final List<RouteBase> pocketMoneyRoutes = [
  materialRoute(
    path: Routes.pocketMoney,
    builder: (_, _) => const PocketMoneyPage(),
  ),
  materialRoute(
    path: Routes.pocketMoneyChildTemplate,
    builder: (_, state) =>
        MoneyAccountPage(profileId: state.pathParameters['id']!),
  ),
];
