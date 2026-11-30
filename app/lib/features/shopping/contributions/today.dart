import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/shopping/ui/shopping_today.dart';
import 'package:wuselwall/features/today/application/today_slots.dart';
import 'package:wuselwall/features/today/domain/notice.dart';

/// What this module adds to the adult Today tab (ADR-024): another adult's running trip
/// among the notices, and the open items of the default list under the agenda.
final List<Contribution<Object?>> shoppingTodayContributions = [
  todayNoticeSlot.add((kind: NoticeKind.shopping, look: shoppingNoticeLook)),
  todaySummarySlot.add(shoppingTodayBlock, order: 10),
  todayRefreshSlot.add(refreshShoppingToday),
];
