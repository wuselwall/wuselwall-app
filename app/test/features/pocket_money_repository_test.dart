import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/core/error/failure.dart';
import 'package:wuselwall/features/pocket_money/data/pocket_money_repository.dart';
import 'package:wuselwall/features/pocket_money/domain/pocket_money_models.dart';

import '../support/fake_tasks.dart';

// The repository against the JSON of specs/31 "Reads" and "Writes".

const _account = {
  'profile_id': 'p-lotta',
  'balance_minor': 3550,
  'currency': 'CHF',
  'rule': {
    'id': 'r1',
    'amount_minor': 500,
    'cadence': 'weekly',
    'weekday': 6,
    'month_day': null,
    'starts_on': '2026-12-01',
    'paused': false,
    'next_on': '2026-12-05',
  },
  'goal': {
    'id': 'g1',
    'title': 'Lego-Set',
    'price_minor': 4500,
    'icon_key': 'gift',
    'reached_at': null,
    'progress_permille': 788,
    'remaining_minor': 950,
  },
  'request': {
    'id': 'q1',
    'amount_minor': 1200,
    'note': 'Kiosk',
    'requested_at': '2026-12-03T09:00:00Z',
  },
};

void main() {
  group('models', () {
    test('an account reads every field of specs/31', () {
      final a = MoneyAccount.fromJson(_account);
      expect(a.profileId, 'p-lotta');
      expect(a.balanceMinor, 3550);
      expect(a.currency, 'CHF');
      expect(a.wallOnly, isFalse);
      final rule = a.rule!;
      expect(rule.amountMinor, 500);
      expect(rule.cadence, MoneyCadence.weekly);
      expect(rule.weekday, 6);
      expect(rule.monthDay, isNull);
      expect(rule.monthLast, isFalse);
      expect(rule.startsOn, DateTime(2026, 12));
      expect(rule.nextOn, DateTime(2026, 12, 5));
      final goal = a.goal!;
      expect(goal.title, 'Lego-Set');
      expect(goal.priceMinor, 4500);
      expect(goal.iconKey, 'gift');
      expect(goal.reachedAt, isNull);
      expect(goal.progressPermille, 788);
      expect(goal.remainingMinor, 950);
      expect(goal.covered, isFalse);
      expect(a.request!.amountMinor, 1200);
      expect(a.request!.note, 'Kiosk');
    });

    test('rule, goal and request may be null; a monthly rule may say last', () {
      final a = MoneyAccount.fromJson({
        'profile_id': 'p',
        'balance_minor': -200,
        'currency': 'EUR',
        'rule': {
          'id': 'r',
          'amount_minor': 2000,
          'cadence': 'monthly',
          'weekday': null,
          'month_day': 'last',
          'starts_on': '2026-12-01',
          'paused': true,
          'next_on': null,
        },
        'goal': null,
        'request': null,
      });
      expect(a.balance, -200);
      expect(a.rule!.monthLast, isTrue);
      expect(a.rule!.paused, isTrue);
      expect(a.rule!.nextOn, isNull);
      expect(a.goal, isNull);
      expect(a.request, isNull);
    });

    test('the wall gets the goal and nothing else', () {
      final a = MoneyAccount.fromJson({
        'profile_id': 'p',
        'goal': {
          'title': 'Velo',
          'icon_key': 'bicycle',
          'progress_permille': 400,
        },
      });
      expect(a.wallOnly, isTrue);
      expect(a.goal!.progress, 0.4);
      expect(a.goal!.priceMinor, isNull);
      expect(a.goal!.remainingMinor, isNull);
    });

    test('a history page, and a reason this app does not know is left out', () {
      final page = MoneyHistoryPage.fromJson({
        'items': [
          {
            'id': 't1',
            'amount_minor': -1200,
            'reason': 'payout',
            'note': 'Kiosk',
            'booked_on': '2026-12-03',
            'created_at': '2026-12-03T10:00:00Z',
            'created_by_profile_id': 'p-papa',
            'request_id': 'q1',
          },
          {
            'id': 't2',
            'amount_minor': 100,
            'reason': 'interest',
            'note': null,
            'booked_on': '2026-12-02',
          },
        ],
        'next_before': 't1',
      });
      expect(page.items, hasLength(1));
      final b = page.items.single;
      expect(b.amountMinor, -1200);
      expect(b.reason, MoneyReason.payout);
      expect(b.bookedOn, DateTime(2026, 12, 3));
      expect(b.requestId, 'q1');
      expect(page.nextBefore, 't1');
    });

    test('due days: weekly, monthly on a day, and the month\'s last day', () {
      final weekly = AllowanceRule(
        id: 'r',
        amountMinor: 1,
        cadence: MoneyCadence.weekly,
        weekday: DateTime.saturday,
        startsOn: DateTime(2026, 12, 6),
      );
      expect(weekly.dueDays(DateTime(2026, 12), DateTime(2026, 12, 20)), [
        DateTime(2026, 12, 12),
        DateTime(2026, 12, 19),
      ], reason: 'not before the start');
      final last = AllowanceRule(
        id: 'r',
        amountMinor: 1,
        cadence: MoneyCadence.monthly,
        monthLast: true,
        startsOn: DateTime(2027),
      );
      expect(last.dueDays(DateTime(2027, 2), DateTime(2027, 3, 31)), [
        DateTime(2027, 2, 28),
        DateTime(2027, 3, 31),
      ]);
      final paused = AllowanceRule(
        id: 'r',
        amountMinor: 1,
        cadence: MoneyCadence.monthly,
        monthDay: 1,
        startsOn: DateTime(2027),
        paused: true,
      );
      expect(paused.dueDays(DateTime(2027), DateTime(2027, 3)), isEmpty);
    });
  });

  group('repository', () {
    test(
      'reads the accounts with the acting profile, kept per person',
      () async {
        final api = FakeTasksApi(
          replies: {
            'pocket_money': [_account],
          },
        );
        final repo = PocketMoneyRepository(api);
        final accounts = (await repo.accounts(actor: 'p-papa')).unwrap();
        expect(accounts.single.balanceMinor, 3550);
        expect(api.named('pocket_money').single.params, {'p_actor': 'p-papa'});
      },
    );

    test('pages the history', () async {
      final api = FakeTasksApi(
        replies: {
          'pocket_money_history': {'items': <Object>[], 'next_before': null},
        },
      );
      await PocketMoneyRepository(api)
          .history(actor: 'p-lotta', profileId: 'p-lotta', before: 't9');
      expect(api.named('pocket_money_history').single.params, {
        'p_actor': 'p-lotta',
        'p_profile': 'p-lotta',
        'p_before': 't9',
        'p_limit': 50,
      });
    });

    test(
      'a weekly and a monthly rule are sent as the server takes them',
      () async {
        final api = FakeTasksApi(
          replies: {
            'allowance_save': {'id': 'r', 'booked': 0, 'next_on': '2026-12-05'},
          },
        );
        final repo = PocketMoneyRepository(api);
        final next = await repo.saveRule(
          actor: 'p-papa',
          profileId: 'p-lotta',
          amountMinor: 500,
          cadence: MoneyCadence.weekly,
          weekday: 6,
          startsOn: DateTime(2026, 12, 5),
        );
        expect(next.unwrap(), DateTime(2026, 12, 5));
        await repo.saveRule(
          actor: 'p-papa',
          profileId: 'p-lotta',
          amountMinor: 2000,
          cadence: MoneyCadence.monthly,
          monthLast: true,
        );
        final calls = api.named('allowance_save');
        expect(calls[0].params!['p_rule'], {
          'profile_id': 'p-lotta',
          'amount_minor': 500,
          'cadence': 'weekly',
          'weekday': 6,
          'starts_on': '2026-12-05',
        });
        expect(calls[1].params!['p_rule'], {
          'profile_id': 'p-lotta',
          'amount_minor': 2000,
          'cadence': 'monthly',
          'month_day': 'last',
        });
      },
    );

    test('a booking carries its key, reason, amount and note', () async {
      final api = FakeTasksApi(
        replies: {
          'pocket_money_book': {
            'id': 't',
            'balance_minor': 5550,
            'replayed': true,
          },
        },
      );
      final booked = (await PocketMoneyRepository(api).book(
        actor: 'p-papa',
        key: 'k-1',
        profileId: 'p-lotta',
        reason: MoneyReason.gift,
        amountMinor: 2000,
        note: 'Oma',
      )).unwrap();
      expect(booked.balanceMinor, 5550);
      expect(booked.replayed, isTrue);
      expect(api.named('pocket_money_book').single.params!['p_booking'], {
        'key': 'k-1',
        'profile_id': 'p-lotta',
        'reason': 'gift',
        'amount_minor': 2000,
        'note': 'Oma',
      });
    });

    test('requests, decisions and goals', () async {
      final api = FakeTasksApi(
        replies: {
          'pocket_money_request': {'id': 'q'},
          'pocket_money_withdraw': {'id': 'q'},
          'pocket_money_decide': {
            'id': 'q',
            'status': 'declined',
            'transaction_id': null,
          },
          'savings_goal_save': {
            'id': 'g',
            'reached_at': '2026-12-03T10:00:00Z',
          },
          'savings_goal_close': {'id': 'g'},
        },
      );
      final repo = PocketMoneyRepository(api);
      expect(
        (await repo.request(actor: 'p-lotta', amountMinor: 1200)).unwrap(),
        'q',
      );
      await repo.withdraw(actor: 'p-lotta');
      await repo.decide(
        actor: 'p-papa',
        requestId: 'q',
        approve: false,
        reason: 'Erst nach den Ferien',
      );
      final goal = (await repo.saveGoal(
        actor: 'p-lotta',
        profileId: null,
        title: 'Velo',
        priceMinor: 30000,
        iconKey: 'bicycle',
      )).unwrap();
      expect(goal.reachedAt, isNotNull);
      await repo.closeGoal(actor: 'p-papa', profileId: 'p-lotta');
      expect(api.named('pocket_money_decide').single.params, {
        'p_actor': 'p-papa',
        'p_request_id': 'q',
        'p_approve': false,
        'p_reason': 'Erst nach den Ferien',
      });
      expect(api.named('savings_goal_save').single.params!['p_goal'], {
        'title': 'Velo',
        'price_minor': 30000,
        'icon_key': 'bicycle',
      }, reason: 'a child sets its own goal: no profile');
      expect(api.named('savings_goal_close').single.params, {
        'p_actor': 'p-papa',
        'p_profile': 'p-lotta',
      });
    });

    test('a refusal comes back as a failure with its hint', () async {
      final api = FakeTasksApi()
        ..failures['pocket_money_request'] = const ValidationFailure(
          code: 'money_balance_insufficient',
        );
      final result = await PocketMoneyRepository(api)
          .request(actor: 'p-lotta', amountMinor: 99999);
      expect(result.failureOrNull?.code, 'money_balance_insufficient');
    });

    test('switched off it reads nothing and asks the server nothing', () async {
      final api = FakeTasksApi();
      final repo = SwitchedOffPocketMoneyRepository(api);
      expect((await repo.accounts(actor: 'p-papa')).unwrap(), isEmpty);
      expect(
        (await repo.history(actor: 'p-papa', profileId: 'p')).unwrap().items,
        isEmpty,
      );
      expect(api.calls, isEmpty);
    });
  });
}
