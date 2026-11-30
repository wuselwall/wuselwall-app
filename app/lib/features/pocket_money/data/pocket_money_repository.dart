import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/server/server_providers.dart';
import 'package:wuselwall/core/supabase/api_client.dart';
import 'package:wuselwall/core/supabase/supabase_providers.dart';
import 'package:wuselwall/features/pocket_money/domain/pocket_money_models.dart';
import 'package:wuselwall/features/settings/application/household_settings_providers.dart';

/// The id the server knows pocket money by: the setting `module.pocket_money` switches it.
const pocketMoneyModuleId = 'pocket_money';

/// The server keeps the children's pocket money (specs/31). Announced by the migration
/// 20261201100000.
const featurePocketMoney = 'pocket-money';

/// The functions of pocket money (specs/31): two reads and the writes, each naming the
/// acting profile, which the server checks against the device. Reads go through the read
/// cache, so a child sees its balance without network; writes need the server.
class PocketMoneyRepository {
  const PocketMoneyRepository(this._api);

  final ApiClient _api;

  /// The accounts [actor] may see: every child's for an adult, its own for a child, and
  /// on the wall (no [actor]) at most the goals. Kept per person, so a shared device never
  /// shows one child's stored answer to another.
  Future<Result<List<MoneyAccount>>> accounts({String? actor}) => _api.rpc(
    'pocket_money',
    params: {'p_actor': actor},
    cacheKey: 'pocket-money:${actor ?? 'wall'}',
    parse: (json) => [
      for (final row in (json as List?) ?? const [])
        MoneyAccount.fromJson(Map<String, dynamic>.from(row as Map)),
    ],
  );

  /// One child's bookings, newest first, [limit] at a time; [before] is the previous
  /// page's [MoneyHistoryPage.nextBefore]. The first page is kept for a restart without
  /// network.
  Future<Result<MoneyHistoryPage>> history({
    required String? actor,
    required String profileId,
    String? before,
    int limit = 50,
  }) => _api.rpc(
    'pocket_money_history',
    params: {
      'p_actor': actor,
      'p_profile': profileId,
      'p_before': before,
      'p_limit': limit,
    },
    cacheKey: before == null ? 'pocket-money-history:$actor:$profileId' : null,
    parse: MoneyHistoryPage.fromJson,
  );

  /// Sets or changes a child's allowance. A monthly rule takes [monthDay] 1–28 or
  /// [monthLast]; [startsOn] is today or later (null: today).
  Future<Result<DateTime?>> saveRule({
    required String? actor,
    required String profileId,
    required int amountMinor,
    required MoneyCadence cadence,
    int? weekday,
    int? monthDay,
    bool monthLast = false,
    DateTime? startsOn,
  }) => _api.rpc(
    'allowance_save',
    params: {
      'p_actor': actor,
      'p_rule': {
        'profile_id': profileId,
        'amount_minor': amountMinor,
        'cadence': cadence.name,
        if (cadence == MoneyCadence.weekly) 'weekday': weekday,
        if (cadence == MoneyCadence.monthly)
          'month_day': monthLast ? 'last' : monthDay,
        'starts_on': ?(startsOn == null ? null : moneyDayWire(startsOn)),
      },
    },
    parse: (json) => parseMoneyDay((json as Map?)?['next_on']),
  );

  /// Pauses or resumes a child's allowance.
  Future<Result<void>> pauseRule({
    required String? actor,
    required String profileId,
    required bool paused,
  }) => _api.rpc(
    'allowance_pause',
    params: {'p_actor': actor, 'p_profile': profileId, 'p_paused': paused},
    parse: (_) {},
  );

  /// Books by hand: a gift, a payout, a purchase, a correction or the opening balance.
  /// [key] makes it happen once: the sheet creates it when it opens and sends the same
  /// one again on a retry. [amountMinor] is positive, except for an adjustment, which
  /// is signed.
  Future<Result<MoneyBooked>> book({
    required String? actor,
    required String key,
    required String profileId,
    required MoneyReason reason,
    required int amountMinor,
    String? note,
    DateTime? bookedOn,
  }) => _api.rpc(
    'pocket_money_book',
    params: {
      'p_actor': actor,
      'p_booking': {
        'key': key,
        'profile_id': profileId,
        'reason': reason.name,
        'amount_minor': amountMinor,
        'note': ?note,
        'booked_on': ?(bookedOn == null ? null : moneyDayWire(bookedOn)),
      },
    },
    parse: (json) {
      final map = Map<String, dynamic>.from(json! as Map);
      return (
        id: map['id'] as String,
        balanceMinor: (map['balance_minor'] as num).toInt(),
        replayed: map['replayed'] == true,
      );
    },
  );

  /// The acting child asks for a payout.
  Future<Result<String>> request({
    required String? actor,
    required int amountMinor,
    String? note,
  }) => _api.rpc(
    'pocket_money_request',
    params: {'p_actor': actor, 'p_amount_minor': amountMinor, 'p_note': note},
    parse: (json) => (json! as Map)['id'] as String,
  );

  /// The acting child takes its open request back.
  Future<Result<void>> withdraw({required String? actor}) => _api.rpc(
    'pocket_money_withdraw',
    params: {'p_actor': actor},
    parse: (_) {},
  );

  /// A guardian decides a request: confirming books the payout, declining needs
  /// [reason], which the child reads.
  Future<Result<void>> decide({
    required String? actor,
    required String requestId,
    required bool approve,
    String? reason,
  }) => _api.rpc(
    'pocket_money_decide',
    params: {
      'p_actor': actor,
      'p_request_id': requestId,
      'p_approve': approve,
      'p_reason': reason,
    },
    parse: (_) {},
  );

  /// Sets or changes a child's goal: the acting child's own when [profileId] is null.
  Future<Result<GoalSaved>> saveGoal({
    required String? actor,
    required String? profileId,
    required String title,
    required int priceMinor,
    String? iconKey,
  }) => _api.rpc(
    'savings_goal_save',
    params: {
      'p_actor': actor,
      'p_goal': {
        'profile_id': ?profileId,
        'title': title,
        'price_minor': priceMinor,
        'icon_key': iconKey,
      },
    },
    parse: (json) {
      final map = Map<String, dynamic>.from(json! as Map);
      return (
        id: map['id'] as String,
        reachedAt: DateTime.tryParse(map['reached_at'] as String? ?? ''),
      );
    },
  );

  /// Closes a child's open goal: the acting child's own when [profileId] is null.
  Future<Result<void>> closeGoal({required String? actor, String? profileId}) =>
      _api.rpc(
        'savings_goal_close',
        params: {'p_actor': actor, 'p_profile': profileId},
        parse: (_) {},
      );
}

/// Whether this family keeps pocket money: the server has it (specs/31) and the family
/// switched it on (ADR-024, `module.pocket_money`, off by default). A server older than
/// the module has no switch, which would count as on: the feature decides there, and the
/// switch must be in the catalogue. While the family's settings load, the switches are not
/// known yet and every module counts as on; pocket money, which starts off, waits instead,
/// so it never shows and goes.
final pocketMoneyOnProvider = Provider<bool>(
  (ref) =>
      ref.watch(serverSupportsProvider(featurePocketMoney)) &&
      ref.watch(
        householdSettingsProvider.select(
          (s) =>
              s.value?.any((e) => e.key == 'module.$pocketMoneyModuleId') ??
              false,
        ),
      ) &&
      ref.watch(moduleOnProvider(pocketMoneyModuleId)),
);

/// The repository while pocket money is on; [SwitchedOffPocketMoneyRepository] while it
/// is off or the server lacks it, so no reader asks the server anything.
final Provider<PocketMoneyRepository> pocketMoneyRepositoryProvider =
    Provider<PocketMoneyRepository>((ref) {
      final api = ref.watch(apiClientProvider);
      return ref.watch(pocketMoneyOnProvider)
          ? PocketMoneyRepository(api)
          : SwitchedOffPocketMoneyRepository(api);
    });

/// The repository while pocket money is off: every read answers empty and asks the
/// server nothing. A write still goes to the server, which refuses it with WW-MOD-001
/// (`errModuleOff`); no screen offers one while it is off.
class SwitchedOffPocketMoneyRepository extends PocketMoneyRepository {
  const SwitchedOffPocketMoneyRepository(super.api);

  @override
  Future<Result<List<MoneyAccount>>> accounts({String? actor}) async =>
      const Ok([]);

  @override
  Future<Result<MoneyHistoryPage>> history({
    required String? actor,
    required String profileId,
    String? before,
    int limit = 50,
  }) async => const Ok(MoneyHistoryPage.empty);
}
