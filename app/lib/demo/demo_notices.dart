import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/demo/demo_clock.dart';
import 'package:wuselwall/demo/demo_data.dart';
import 'package:wuselwall/demo/demo_pocket_money.dart';
import 'package:wuselwall/features/today/data/notices_repository.dart';
import 'package:wuselwall/features/today/domain/notice.dart';

/// One join notice for the screenshots: the mother has just joined. With [pocketMoney]
/// also the daughter's request for the parents and the father's yes for the son (specs/31).
/// In memory only; "Gesehen" removes it until the demo is reloaded.
class DemoNoticesRepository implements NoticesRepository {
  DemoNoticesRepository({bool pocketMoney = false})
    : _notices = [
        AppNotice(
          key: 'join:1',
          kind: NoticeKind.join,
          name: DemoData.name(DemoData.mama),
          at: DemoClock.now().subtract(const Duration(hours: 2)),
        ),
        if (pocketMoney) ...[
          AppNotice(
            key: 'money_request:request-daughter',
            kind: NoticeKind.moneyRequest,
            name: DemoData.name(DemoData.daughter),
            profileId: DemoData.daughter,
            at: DemoClock.now().subtract(const Duration(minutes: 20)),
            data: {
              'request_id': 'request-daughter',
              'amount_minor': 1200,
              'currency': DemoPocketMoneyRepository.currency,
              'note': DemoData.tr4('Kiosk', 'Sweets', 'Bonbons', 'Chuches'),
            },
          ),
          AppNotice(
            key: 'money_decided:request-son',
            kind: NoticeKind.moneyDecided,
            name: DemoData.name(DemoData.papa),
            profileId: DemoData.papa,
            at: DemoClock.now().subtract(const Duration(hours: 1)),
            data: {
              'request_id': 'request-son',
              'status': 'approved',
              'amount_minor': 500,
              'currency': DemoPocketMoneyRepository.currency,
              'reason': null,
            },
          ),
        ],
      ];

  final List<AppNotice> _notices;

  /// A child sees the answers to its own requests, an adult the children's requests.
  @override
  Future<Result<List<AppNotice>>> notices({required String actor}) async {
    final child = actor == DemoData.daughter || actor == DemoData.son;
    return Ok([
      for (final n in _notices)
        if (switch (n.kind) {
          NoticeKind.moneyRequest => !child,
          NoticeKind.moneyDecided => actor == DemoData.son,
          _ => !child,
        })
          n,
    ]);
  }

  @override
  Future<Result<void>> dismiss({
    required String actor,
    required String key,
  }) async {
    _notices.removeWhere((n) => n.key == key);
    return const Ok(null);
  }
}
