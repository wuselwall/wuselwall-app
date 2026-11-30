import 'package:wuselwall/core/error/failure.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/features/pocket_money/data/pocket_money_repository.dart';
import 'package:wuselwall/features/pocket_money/domain/pocket_money_models.dart';

import 'fake_tasks.dart';

/// One call to the fake, with its arguments.
typedef MoneyCall = ({String name, Map<String, Object?> args});

/// In-memory pocket money as the server keeps it (specs/31): an adult reads every child,
/// a child only itself, the wall only the goals (with `on_wall`). Records every call.
/// A failure in [failOnce] answers the next call of that name, then it is gone.
class FakePocketMoneyRepository extends PocketMoneyRepository {
  FakePocketMoneyRepository({
    required Map<String, MoneyAccount> accounts,
    this.children = const {},
    Map<String, List<MoneyBooking>> history = const {},
    this.onWall = false,
    this.kiosk = false,
  }) : _accounts = {...accounts},
       _history = {
         for (final MapEntry(:key, :value) in history.entries) key: [...value],
       },
       super(FakeTasksApi());

  final Map<String, MoneyAccount> _accounts;
  final Map<String, List<MoneyBooking>> _history;

  /// The ids of the children: a child acting reads only its own account.
  final Set<String> children;
  bool onWall;

  /// The device is the wall: whoever acts, only the goals come (specs/31 "Reads").
  final bool kiosk;

  final calls = <MoneyCall>[];
  final failOnce = <String, Failure>{};
  final _keys = <String, String>{};
  var _seq = 0;

  List<MoneyCall> named(String name) => [
    for (final c in calls)
      if (c.name == name) c,
  ];

  MoneyAccount? account(String id) => _accounts[id];

  Result<T>? _fail<T>(String name) {
    final failure = failOnce.remove(name);
    return failure == null ? null : Err(failure);
  }

  void _put(
    String id, {
    int? balance,
    AllowanceRule? rule,
    bool clearRule = false,
    SavingsGoal? goal,
    bool clearGoal = false,
    MoneyRequest? request,
    bool clearRequest = false,
  }) {
    final a = _accounts[id]!;
    _accounts[id] = MoneyAccount(
      profileId: id,
      balanceMinor: balance ?? a.balanceMinor,
      currency: a.currency,
      rule: clearRule ? null : rule ?? a.rule,
      goal: clearGoal ? null : goal ?? a.goal,
      request: clearRequest ? null : request ?? a.request,
    );
  }

  @override
  Future<Result<List<MoneyAccount>>> accounts({String? actor}) async {
    calls.add((name: 'accounts', args: {'actor': actor}));
    if (_fail<List<MoneyAccount>>('accounts') case final f?) return f;
    if (actor == null || kiosk) {
      if (!onWall) return const Ok([]);
      return Ok([
        for (final a in _accounts.values)
          MoneyAccount(
            profileId: a.profileId,
            goal: a.goal == null
                ? null
                : SavingsGoal(
                    title: a.goal!.title,
                    iconKey: a.goal!.iconKey,
                    progressPermille: a.goal!.progressPermille,
                  ),
          ),
      ]);
    }
    if (children.contains(actor)) {
      return Ok([?_accounts[actor]]);
    }
    return Ok(_accounts.values.toList());
  }

  @override
  Future<Result<MoneyHistoryPage>> history({
    required String? actor,
    required String profileId,
    String? before,
    int limit = 50,
  }) async {
    calls.add((name: 'history', args: {'actor': actor, 'profile': profileId}));
    if (children.contains(actor) && actor != profileId) {
      return const Err(PermissionFailure(code: 'money_not_yours'));
    }
    return Ok(MoneyHistoryPage(items: [...?_history[profileId]]));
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
    calls.add((
      name: 'saveRule',
      args: {
        'profile': profileId,
        'amount': amountMinor,
        'cadence': cadence,
        'weekday': weekday,
        'monthDay': monthDay,
        'monthLast': monthLast,
        'startsOn': startsOn,
      },
    ));
    if (_fail<DateTime?>('saveRule') case final f?) return f;
    final rule = AllowanceRule(
      id: 'r-$profileId',
      amountMinor: amountMinor,
      cadence: cadence,
      weekday: weekday,
      monthDay: monthDay,
      monthLast: monthLast,
      startsOn: startsOn ?? DateTime(2026),
      nextOn: startsOn,
    );
    _put(profileId, rule: rule);
    return Ok(rule.nextOn);
  }

  @override
  Future<Result<void>> pauseRule({
    required String? actor,
    required String profileId,
    required bool paused,
  }) async {
    calls.add((
      name: 'pauseRule',
      args: {'profile': profileId, 'paused': paused},
    ));
    final r = _accounts[profileId]?.rule;
    if (r == null) {
      return const Err(NotFoundFailure(code: 'money_rule_not_found'));
    }
    _put(
      profileId,
      rule: AllowanceRule(
        id: r.id,
        amountMinor: r.amountMinor,
        cadence: r.cadence,
        weekday: r.weekday,
        monthDay: r.monthDay,
        monthLast: r.monthLast,
        startsOn: r.startsOn,
        paused: paused,
        nextOn: paused ? null : r.nextOn,
      ),
    );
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
    calls.add((
      name: 'book',
      args: {
        'key': key,
        'profile': profileId,
        'reason': reason,
        'amount': amountMinor,
        'note': note,
      },
    ));
    if (_fail<MoneyBooked>('book') case final f?) return f;
    final a = _accounts[profileId]!;
    if (_keys[key] case final id?) {
      return Ok((id: id, balanceMinor: a.balance, replayed: true));
    }
    final signed = reason.debit ? -amountMinor : amountMinor;
    final id = 't${++_seq}';
    _keys[key] = id;
    _put(profileId, balance: a.balance + signed);
    (_history[profileId] ??= []).insert(
      0,
      MoneyBooking(
        id: id,
        amountMinor: signed,
        reason: reason,
        note: note,
        bookedOn: DateTime(2026, 12, 3),
      ),
    );
    return Ok((id: id, balanceMinor: a.balance + signed, replayed: false));
  }

  @override
  Future<Result<String>> request({
    required String? actor,
    required int amountMinor,
    String? note,
  }) async {
    calls.add((
      name: 'request',
      args: {'actor': actor, 'amount': amountMinor, 'note': note},
    ));
    if (_fail<String>('request') case final f?) return f;
    final id = 'q${++_seq}';
    _put(
      actor!,
      request: MoneyRequest(id: id, amountMinor: amountMinor, note: note),
    );
    return Ok(id);
  }

  @override
  Future<Result<void>> withdraw({required String? actor}) async {
    calls.add((name: 'withdraw', args: {'actor': actor}));
    _put(actor!, clearRequest: true);
    return const Ok(null);
  }

  @override
  Future<Result<void>> decide({
    required String? actor,
    required String requestId,
    required bool approve,
    String? reason,
  }) async {
    calls.add((
      name: 'decide',
      args: {'request': requestId, 'approve': approve, 'reason': reason},
    ));
    if (_fail<void>('decide') case final f?) return f;
    final a = _accounts.values.firstWhere((a) => a.request?.id == requestId);
    final amount = a.request!.amountMinor;
    _put(
      a.profileId,
      clearRequest: true,
      balance: approve ? a.balance - amount : a.balance,
    );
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
    calls.add((
      name: 'saveGoal',
      args: {
        'actor': actor,
        'profile': profileId,
        'title': title,
        'price': priceMinor,
        'icon': iconKey,
      },
    ));
    final id = profileId ?? actor!;
    final balance = _accounts[id]!.balance;
    _put(
      id,
      goal: SavingsGoal(
        id: 'g-$id',
        title: title,
        priceMinor: priceMinor,
        iconKey: iconKey,
        progressPermille: (balance * 1000 ~/ priceMinor).clamp(0, 1000),
        remainingMinor: (priceMinor - balance).clamp(0, priceMinor),
      ),
    );
    return Ok((id: 'g-$id', reachedAt: null));
  }

  @override
  Future<Result<void>> closeGoal({
    required String? actor,
    String? profileId,
  }) async {
    calls.add((
      name: 'closeGoal',
      args: {'actor': actor, 'profile': profileId},
    ));
    _put(profileId ?? actor!, clearGoal: true);
    return const Ok(null);
  }
}
