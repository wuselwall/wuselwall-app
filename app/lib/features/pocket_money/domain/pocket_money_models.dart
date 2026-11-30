// The pocket money accounts as the server's functions answer them (specs/31 "Reads").
// Amounts are minor units (Rappen, cents) in integers; a balance is never a float.

/// How often the allowance comes.
enum MoneyCadence {
  weekly,
  monthly;

  static MoneyCadence parse(String? wire) =>
      wire == 'monthly' ? MoneyCadence.monthly : MoneyCadence.weekly;
}

/// Why a booking was made (`money_transaction.reason`).
enum MoneyReason {
  /// What the child had when the account was started.
  opening,

  /// The rule's allowance, booked by the server on its day.
  allowance,

  /// Money someone gave the child ("Von Oma").
  gift,

  /// Cash the parents handed out (a confirmed request is one too).
  payout,

  /// Something the parents paid for the child from its money.
  purchase,

  /// A correction, with a note.
  adjustment;

  /// Null for a reason this app does not know (a newer server).
  static MoneyReason? parse(String? wire) {
    for (final reason in values) {
      if (reason.name == wire) return reason;
    }
    return null;
  }

  /// Whether the booking lowers the balance (an adjustment goes either way).
  bool get debit => this == payout || this == purchase;

  /// The reasons a parent books by hand (`api.pocket_money_book`).
  static const booked = [gift, payout, purchase, adjustment, opening];
}

/// A day as the server writes it, `2026-12-05`, at local midnight.
DateTime? parseMoneyDay(Object? value) {
  if (value is! String) return null;
  final parsed = DateTime.tryParse(value);
  return parsed == null
      ? null
      : DateTime(parsed.year, parsed.month, parsed.day);
}

/// [day] as the server takes it.
String moneyDayWire(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

int _int(Object? value) => (value as num?)?.toInt() ?? 0;

/// A child's allowance rule: one per child.
class AllowanceRule {
  const AllowanceRule({
    required this.id,
    required this.amountMinor,
    required this.cadence,
    required this.startsOn,
    this.weekday,
    this.monthDay,
    this.monthLast = false,
    this.paused = false,
    this.nextOn,
  });

  factory AllowanceRule.fromJson(Map<String, dynamic> json) {
    final monthDay = json['month_day'];
    return AllowanceRule(
      id: json['id'] as String,
      amountMinor: _int(json['amount_minor']),
      cadence: MoneyCadence.parse(json['cadence'] as String?),
      weekday: (json['weekday'] as num?)?.toInt(),
      monthDay: monthDay is num ? monthDay.toInt() : null,
      monthLast: monthDay == 'last',
      startsOn: parseMoneyDay(json['starts_on']) ?? DateTime(2000),
      paused: json['paused'] == true,
      nextOn: parseMoneyDay(json['next_on']),
    );
  }

  final String id;
  final int amountMinor;
  final MoneyCadence cadence;

  /// ISO weekday, 1 = Monday, for a weekly rule.
  final int? weekday;

  /// The day of the month (1–28) for a monthly rule, unless [monthLast].
  final int? monthDay;
  final bool monthLast;
  final DateTime startsOn;
  final bool paused;

  /// The next day the allowance comes; null while paused.
  final DateTime? nextOn;

  /// The days the allowance comes from [from] through [to], both included: the rule's
  /// weekday or day of the month, never before [startsOn], none while paused.
  List<DateTime> dueDays(DateTime from, DateTime to) {
    if (paused) return const [];
    final days = <DateTime>[];
    for (
      var d = DateTime(from.year, from.month, from.day);
      !d.isAfter(to);
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      if (d.isBefore(startsOn)) continue;
      final due = switch (cadence) {
        MoneyCadence.weekly => d.weekday == weekday,
        MoneyCadence.monthly =>
          monthLast
              ? DateTime(d.year, d.month, d.day + 1).month != d.month
              : d.day == monthDay,
      };
      if (due) days.add(d);
    }
    return days;
  }
}

/// A child's savings goal. On the wall only [title], [iconKey] and [progressPermille]
/// come: no amount.
class SavingsGoal {
  const SavingsGoal({
    required this.title,
    required this.progressPermille,
    this.id,
    this.priceMinor,
    this.iconKey,
    this.reachedAt,
    this.remainingMinor,
  });

  factory SavingsGoal.fromJson(Map<String, dynamic> json) => SavingsGoal(
    id: json['id'] as String?,
    title: (json['title'] as String?) ?? '',
    priceMinor: (json['price_minor'] as num?)?.toInt(),
    iconKey: json['icon_key'] as String?,
    reachedAt: DateTime.tryParse(json['reached_at'] as String? ?? ''),
    progressPermille: _int(json['progress_permille']).clamp(0, 1000),
    remainingMinor: (json['remaining_minor'] as num?)?.toInt(),
  );

  final String? id;
  final String title;
  final int? priceMinor;
  final String? iconKey;

  /// When the balance first reached the price; set once per goal.
  final DateTime? reachedAt;

  /// The balance against the price, 0–1000.
  final int progressPermille;

  /// What is still missing; 0 once the balance covers the price.
  final int? remainingMinor;

  double get progress => progressPermille / 1000;
  bool get covered => progressPermille >= 1000;
}

/// The child's open request for a payout.
class MoneyRequest {
  const MoneyRequest({
    required this.id,
    required this.amountMinor,
    this.note,
    this.requestedAt,
  });

  factory MoneyRequest.fromJson(Map<String, dynamic> json) => MoneyRequest(
    id: json['id'] as String,
    amountMinor: _int(json['amount_minor']),
    note: json['note'] as String?,
    requestedAt: DateTime.tryParse(json['requested_at'] as String? ?? ''),
  );

  final String id;
  final int amountMinor;
  final String? note;
  final DateTime? requestedAt;
}

/// One child's account as [profileId]'s family sees it. On the wall (with
/// `pocket_money.on_wall`) only the goal comes: [wallOnly], and no amount at all.
class MoneyAccount {
  const MoneyAccount({
    required this.profileId,
    this.balanceMinor,
    this.currency,
    this.rule,
    this.goal,
    this.request,
  });

  factory MoneyAccount.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? obj(String key) =>
        json[key] is Map ? Map<String, dynamic>.from(json[key] as Map) : null;
    final rule = obj('rule');
    final goal = obj('goal');
    final request = obj('request');
    return MoneyAccount(
      profileId: json['profile_id'] as String,
      balanceMinor: (json['balance_minor'] as num?)?.toInt(),
      currency: json['currency'] as String?,
      rule: rule == null ? null : AllowanceRule.fromJson(rule),
      goal: goal == null ? null : SavingsGoal.fromJson(goal),
      request: request == null ? null : MoneyRequest.fromJson(request),
    );
  }

  final String profileId;

  /// Null on the wall, which gets no amounts.
  final int? balanceMinor;
  final String? currency;
  final AllowanceRule? rule;
  final SavingsGoal? goal;
  final MoneyRequest? request;

  bool get wallOnly => balanceMinor == null;
  int get balance => balanceMinor ?? 0;
}

/// One booking of a child's account, newest first in its history.
class MoneyBooking {
  const MoneyBooking({
    required this.id,
    required this.amountMinor,
    required this.reason,
    required this.bookedOn,
    this.note,
    this.createdAt,
    this.createdByProfileId,
    this.requestId,
  });

  /// Null for a reason this app does not know.
  static MoneyBooking? fromJson(Map<String, dynamic> json) {
    final reason = MoneyReason.parse(json['reason'] as String?);
    if (reason == null) return null;
    return MoneyBooking(
      id: json['id'] as String,
      amountMinor: _int(json['amount_minor']),
      reason: reason,
      note: json['note'] as String?,
      bookedOn: parseMoneyDay(json['booked_on']) ?? DateTime(2000),
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      createdByProfileId: json['created_by_profile_id'] as String?,
      requestId: json['request_id'] as String?,
    );
  }

  final String id;

  /// Signed: a payout is negative.
  final int amountMinor;
  final MoneyReason reason;
  final String? note;
  final DateTime bookedOn;
  final DateTime? createdAt;
  final String? createdByProfileId;

  /// Set for the payout of a confirmed request.
  final String? requestId;
}

/// One page of a child's history and where the next one starts.
class MoneyHistoryPage {
  const MoneyHistoryPage({required this.items, this.nextBefore});

  factory MoneyHistoryPage.fromJson(Object? json) {
    final map = json is Map
        ? Map<String, dynamic>.from(json)
        : const <String, dynamic>{};
    return MoneyHistoryPage(
      items: [
        for (final row in (map['items'] as List?) ?? const [])
          ?MoneyBooking.fromJson(Map<String, dynamic>.from(row as Map)),
      ],
      nextBefore: map['next_before'] as String?,
    );
  }

  static const empty = MoneyHistoryPage(items: []);

  final List<MoneyBooking> items;

  /// The id to ask the next page with; null after the last page.
  final String? nextBefore;
}

/// What a booking answers: the new balance, and whether the same key had booked it
/// already (a retry after a lost answer).
typedef MoneyBooked = ({String id, int balanceMinor, bool replayed});

/// What a goal's save answers: whether the balance covers it already.
typedef GoalSaved = ({String id, DateTime? reachedAt});

/// A request's decision as the child's notice carries it (`money_decided`).
class MoneyDecision {
  const MoneyDecision({
    required this.requestId,
    required this.approved,
    required this.amountMinor,
    required this.currency,
    this.reason,
  });

  /// Null for a notice without the fields this needs.
  static MoneyDecision? fromData(Map<String, dynamic> data) {
    final id = data['request_id'];
    if (id is! String) return null;
    return MoneyDecision(
      requestId: id,
      approved: data['status'] == 'approved',
      amountMinor: _int(data['amount_minor']),
      currency: (data['currency'] as String?) ?? 'EUR',
      reason: data['reason'] as String?,
    );
  }

  final String requestId;
  final bool approved;
  final int amountMinor;
  final String currency;
  final String? reason;
}

/// A child's request as the guardians' notice carries it (`money_request`).
class MoneyRequestNotice {
  const MoneyRequestNotice({
    required this.requestId,
    required this.amountMinor,
    required this.currency,
    this.note,
  });

  static MoneyRequestNotice? fromData(Map<String, dynamic> data) {
    final id = data['request_id'];
    if (id is! String) return null;
    return MoneyRequestNotice(
      requestId: id,
      amountMinor: _int(data['amount_minor']),
      currency: (data['currency'] as String?) ?? 'EUR',
      note: data['note'] as String?,
    );
  }

  final String requestId;
  final int amountMinor;
  final String currency;
  final String? note;
}
