import 'package:wuselwall/core/error/failure.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/demo/demo_clock.dart';
import 'package:wuselwall/demo/demo_data.dart';
import 'package:wuselwall/features/pocket_money/data/pocket_money_repository.dart';
import 'package:wuselwall/features/pocket_money/domain/pocket_money_models.dart';

/// The demo family's pocket money (specs/31), for the screenshots and "Try it without a
/// server": the daughter saves for a Lego set and has asked for a payout, the son gets a
/// monthly amount and saves for a football. In memory, relative to the demo clock; writes
/// work until the demo is reloaded. Shown only with `&pocketmoney=on`: the module starts
/// off, as for every family.
class DemoPocketMoneyRepository implements PocketMoneyRepository {
  DemoPocketMoneyRepository() {
    final today = _today;
    DateTime ago(int days) =>
        DateTime(today.year, today.month, today.day - days);
    // The last Saturday on or before today.
    final saturday = ago((today.weekday - DateTime.saturday) % 7);
    _rules[DemoData.daughter] = _Rule(
      amount: 500,
      cadence: MoneyCadence.weekly,
      weekday: DateTime.saturday,
      startsOn: ago(30),
    );
    _rules[DemoData.son] = _Rule(
      amount: 2000,
      cadence: MoneyCadence.monthly,
      monthDay: 1,
      startsOn: ago(60),
    );
    _book(DemoData.daughter, MoneyReason.opening, 1250, null, ago(30));
    _book(
      DemoData.daughter,
      MoneyReason.gift,
      2000,
      DemoData.tr4('Oma', 'Grandma', 'Mamie', 'la abuela'),
      ago(20),
    );
    _book(
      DemoData.daughter,
      MoneyReason.allowance,
      500,
      null,
      ago(7 + (today.weekday - DateTime.saturday) % 7),
    );
    _book(
      DemoData.daughter,
      MoneyReason.payout,
      -700,
      DemoData.tr4('Kino', 'Cinema', 'Cinéma', 'Cine'),
      ago(3),
    );
    _book(DemoData.daughter, MoneyReason.allowance, 500, null, saturday);
    _book(DemoData.son, MoneyReason.opening, 500, null, ago(60));
    _book(DemoData.son, MoneyReason.allowance, 2000, null, ago(today.day - 1));
    _book(
      DemoData.son,
      MoneyReason.purchase,
      -1250,
      DemoData.tr4('Buch', 'Book', 'Livre', 'Libro'),
      ago(5),
    );
    _goals[DemoData.daughter] = _Goal(
      id: 'goal-daughter',
      title: DemoData.tr4(
        'Lego-Set',
        'Lego set',
        'Boîte de Lego',
        'Set de Lego',
      ),
      price: 4500,
      icon: 'gift',
    );
    _goals[DemoData.son] = _Goal(
      id: 'goal-son',
      title: DemoData.tr4('Fussball', 'Football', 'Ballon de foot', 'Balón'),
      price: 3000,
      icon: 'football',
    );
    _requests[DemoData.daughter] = _Request(
      id: 'request-daughter',
      amount: 1200,
      note: DemoData.tr4('Kiosk', 'Sweets', 'Bonbons', 'Chuches'),
    );
  }

  /// The demo family's currency, by the demo's language.
  static String get currency => DemoData.languageCode == 'en' ? 'GBP' : 'EUR';

  static const _children = [DemoData.daughter, DemoData.son];

  final _rules = <String, _Rule>{};
  final _goals = <String, _Goal>{};
  final _requests = <String, _Request>{};
  final _ledger = <String, List<MoneyBooking>>{};
  final _keys = <String, String>{};
  var _seq = 0;

  DateTime get _today {
    final now = DemoClock.now();
    return DateTime(now.year, now.month, now.day);
  }

  int _balance(String child) =>
      (_ledger[child] ?? const []).fold(0, (sum, b) => sum + b.amountMinor);

  MoneyBooking _book(
    String child,
    MoneyReason reason,
    int amount,
    String? note,
    DateTime on, {
    String? requestId,
  }) {
    final booking = MoneyBooking(
      id: 'booking-${++_seq}',
      amountMinor: amount,
      reason: reason,
      note: note,
      bookedOn: on,
      createdAt: DemoClock.now(),
      createdByProfileId: DemoData.papa,
      requestId: requestId,
    );
    (_ledger[child] ??= []).add(booking);
    _checkGoal(child);
    return booking;
  }

  void _checkGoal(String child) {
    final goal = _goals[child];
    if (goal != null &&
        goal.reachedAt == null &&
        _balance(child) >= goal.price) {
      goal.reachedAt = DemoClock.now();
    }
  }

  MoneyAccount _account(String child) {
    final balance = _balance(child);
    final rule = _rules[child];
    final goal = _goals[child];
    final request = _requests[child];
    return MoneyAccount(
      profileId: child,
      balanceMinor: balance,
      currency: currency,
      rule: rule?.toModel(child, _today),
      goal: goal == null
          ? null
          : SavingsGoal(
              id: goal.id,
              title: goal.title,
              priceMinor: goal.price,
              iconKey: goal.icon,
              reachedAt: goal.reachedAt,
              progressPermille: (balance * 1000 ~/ goal.price).clamp(0, 1000),
              remainingMinor: (goal.price - balance).clamp(0, goal.price),
            ),
      request: request == null
          ? null
          : MoneyRequest(
              id: request.id,
              amountMinor: request.amount,
              note: request.note,
              requestedAt: DemoClock.now(),
            ),
    );
  }

  @override
  Future<Result<List<MoneyAccount>>> accounts({String? actor}) async {
    if (actor == null) return const Ok([]);
    if (_children.contains(actor)) return Ok([_account(actor)]);
    return Ok([for (final c in _children) _account(c)]);
  }

  @override
  Future<Result<MoneyHistoryPage>> history({
    required String? actor,
    required String profileId,
    String? before,
    int limit = 50,
  }) async {
    if (_children.contains(actor) && actor != profileId) {
      return const Err(PermissionFailure(code: 'money_not_yours'));
    }
    final items = [...?_ledger[profileId]]
      ..sort((a, b) => b.bookedOn.compareTo(a.bookedOn));
    return Ok(MoneyHistoryPage(items: items));
  }

  @override
  Future<Result<DateTime?>> saveRule({
    required String? actor,
    required String profileId,
    required int amountMinor,
    required MoneyCadence cadence,
    int? weekday,
    int? monthDay,
    bool monthLast = false,
    DateTime? startsOn,
  }) async {
    final rule = _Rule(
      amount: amountMinor,
      cadence: cadence,
      weekday: weekday,
      monthDay: monthDay,
      monthLast: monthLast,
      startsOn: startsOn ?? _today,
      paused: _rules[profileId]?.paused ?? false,
    );
    _rules[profileId] = rule;
    return Ok(rule.toModel(profileId, _today).nextOn);
  }

  @override
  Future<Result<void>> pauseRule({
    required String? actor,
    required String profileId,
    required bool paused,
  }) async {
    final rule = _rules[profileId];
    if (rule == null) {
      return const Err(NotFoundFailure(code: 'money_rule_not_found'));
    }
    rule.paused = paused;
    return const Ok(null);
  }

  @override
  Future<Result<MoneyBooked>> book({
    required String? actor,
    required String key,
    required String profileId,
    required MoneyReason reason,
    required int amountMinor,
    String? note,
    DateTime? bookedOn,
  }) async {
    if (_keys[key] case final id?) {
      return Ok((id: id, balanceMinor: _balance(profileId), replayed: true));
    }
    final signed = reason.debit ? -amountMinor : amountMinor;
    final booking = _book(profileId, reason, signed, note, bookedOn ?? _today);
    _keys[key] = booking.id;
    return Ok((
      id: booking.id,
      balanceMinor: _balance(profileId),
      replayed: false,
    ));
  }

  @override
  Future<Result<String>> request({
    required String? actor,
    required int amountMinor,
    String? note,
  }) async {
    if (actor == null) {
      return const Err(ValidationFailure(code: 'actor_required'));
    }
    if (_requests.containsKey(actor)) {
      return const Err(ValidationFailure(code: 'money_request_open'));
    }
    final id = 'request-${++_seq}';
    _requests[actor] = _Request(id: id, amount: amountMinor, note: note);
    return Ok(id);
  }

  @override
  Future<Result<void>> withdraw({required String? actor}) async {
    _requests.remove(actor);
    return const Ok(null);
  }

  @override
  Future<Result<void>> decide({
    required String? actor,
    required String requestId,
    required bool approve,
    String? reason,
  }) async {
    final entry = _requests.entries
        .where((e) => e.value.id == requestId)
        .firstOrNull;
    if (entry == null) {
      return const Err(NotFoundFailure(code: 'money_request_not_found'));
    }
    _requests.remove(entry.key);
    if (approve) {
      _book(
        entry.key,
        MoneyReason.payout,
        -entry.value.amount,
        entry.value.note,
        _today,
        requestId: requestId,
      );
    }
    return const Ok(null);
  }

  @override
  Future<Result<GoalSaved>> saveGoal({
    required String? actor,
    required String? profileId,
    required String title,
    required int priceMinor,
    String? iconKey,
  }) async {
    final child = profileId ?? actor!;
    final goal = _goals[child] ??= _Goal(
      id: 'goal-${++_seq}',
      title: title,
      price: priceMinor,
      icon: iconKey,
    );
    goal
      ..title = title
      ..price = priceMinor
      ..icon = iconKey;
    _checkGoal(child);
    return Ok((id: goal.id, reachedAt: goal.reachedAt));
  }

  @override
  Future<Result<void>> closeGoal({
    required String? actor,
    String? profileId,
  }) async {
    _goals.remove(profileId ?? actor);
    return const Ok(null);
  }
}

class _Rule {
  _Rule({
    required this.amount,
    required this.cadence,
    required this.startsOn,
    this.weekday,
    this.monthDay,
    this.monthLast = false,
    this.paused = false,
  });

  final int amount;
  final MoneyCadence cadence;
  final int? weekday;
  final int? monthDay;
  final bool monthLast;
  final DateTime startsOn;
  bool paused;

  AllowanceRule toModel(String child, DateTime today) {
    final model = AllowanceRule(
      id: 'rule-$child',
      amountMinor: amount,
      cadence: cadence,
      weekday: weekday,
      monthDay: monthDay,
      monthLast: monthLast,
      startsOn: startsOn,
      paused: paused,
    );
    final next = paused
        ? null
        : model
              .dueDays(
                DateTime(today.year, today.month, today.day + 1),
                DateTime(today.year, today.month + 2, today.day),
              )
              .firstOrNull;
    return AllowanceRule(
      id: model.id,
      amountMinor: amount,
      cadence: cadence,
      weekday: weekday,
      monthDay: monthDay,
      monthLast: monthLast,
      startsOn: startsOn,
      paused: paused,
      nextOn: next,
    );
  }
}

class _Goal {
  _Goal({
    required this.id,
    required this.title,
    required this.price,
    this.icon,
  });

  final String id;
  String title;
  int price;
  String? icon;
  DateTime? reachedAt;
}

class _Request {
  _Request({required this.id, required this.amount, this.note});

  final String id;
  final int amount;
  final String? note;
}
