import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/pocket_money/application/pocket_money_providers.dart';
import 'package:wuselwall/features/pocket_money/ui/money_today.dart';
import 'package:wuselwall/features/today/application/today_slots.dart';
import 'package:wuselwall/features/today/domain/notice.dart';

/// What pocket money adds to the adult Today tab (ADR-024, specs/31): a child's request
/// among a guardian's notices, the answer among a child's, and, for a child whose phone
/// shows the adult register, its balance and goal under the agenda, after the list.
final List<Contribution<Object?>> pocketMoneyTodayContributions = [
  todayNoticeSlot.add((kind: NoticeKind.moneyRequest, look: moneyRequestLook)),
  todayNoticeSlot.add((kind: NoticeKind.moneyDecided, look: moneyDecidedLook)),
  todaySummarySlot.add(moneyTodayBlock, order: 20),
  todayRefreshSlot.add((container) async {
    container.invalidate(moneyAccountsProvider);
  }),
];
