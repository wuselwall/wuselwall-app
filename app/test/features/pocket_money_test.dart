import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/app/theme/ui_register.dart';
import 'package:wuselwall/core/config/app_config.dart';
import 'package:wuselwall/core/error/failure.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/notifications/notification_scheduler.dart';
import 'package:wuselwall/core/server/server_info.dart';
import 'package:wuselwall/demo/demo_repositories.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/board/ui/board_presence.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/identity/ui/pin_pad.dart';
import 'package:wuselwall/features/kid/ui/kid_simple_home.dart';
import 'package:wuselwall/features/kid/ui/kid_today_page.dart';
import 'package:wuselwall/features/pocket_money/application/allowance_reminder_planner.dart';
import 'package:wuselwall/features/pocket_money/application/pocket_money_providers.dart';
import 'package:wuselwall/features/pocket_money/data/pocket_money_repository.dart';
import 'package:wuselwall/features/pocket_money/domain/pocket_money_models.dart';
import 'package:wuselwall/features/pocket_money/ui/kid_money.dart';
import 'package:wuselwall/features/settings/application/settings_groups.dart';
import 'package:wuselwall/features/settings/data/household_settings_repository.dart';
import 'package:wuselwall/features/settings/domain/household_setting.dart';
import 'package:wuselwall/features/settings/ui/settings_search.dart';
import 'package:wuselwall/features/today/application/today_providers.dart';
import 'package:wuselwall/features/today/domain/notice.dart';
import 'package:wuselwall/l10n/generated/app_localizations.dart';

import '../support/fake_notices.dart';
import '../support/fake_notifications.dart';
import '../support/fake_pocket_money.dart';
import '../support/fake_tasks.dart';
import '../support/fakes.dart';

// Pocket money in the app (specs/31, issue #346): the parents' page and a child's
// account, booking, the allowance, requests and their decision, the goal and its
// celebration, the tiles in the kid register, and the module switched off.

const _ben = 'p-ben'; // eight: the simple view
final _de = lookupAppLocalizations(const Locale('de'));
const _nb = ' ';
const _channel = NotificationChannel(id: 'pocket_money', name: 'Taschengeld');

final _members = [
  ...testMembers,
  Member(
    id: _ben,
    displayName: 'Ben',
    color: const Color(0xFF1D4E89),
    role: Role.member,
    active: true,
    isChild: true,
    hasAccount: false,
    birthday: youngChildBirthday(),
  ),
];

MoneyAccount _anna({SavingsGoal? goal, MoneyRequest? request, int? balance}) =>
    MoneyAccount(
      profileId: kidId,
      balanceMinor: balance ?? 3550,
      currency: 'CHF',
      rule: AllowanceRule(
        id: 'r-anna',
        amountMinor: 500,
        cadence: MoneyCadence.weekly,
        weekday: DateTime.saturday,
        startsOn: DateTime(2026, 11),
        nextOn: DateTime(2026, 12, 5),
      ),
      goal:
          goal ??
          const SavingsGoal(
            id: 'g-anna',
            title: 'Lego-Set',
            priceMinor: 4500,
            iconKey: 'gift',
            progressPermille: 788,
            remainingMinor: 950,
          ),
      request: request,
    );

MoneyAccount _benAccount() => const MoneyAccount(
  profileId: _ben,
  balanceMinor: 1250,
  currency: 'CHF',
  goal: SavingsGoal(
    id: 'g-ben',
    title: 'Fussball',
    priceMinor: 3000,
    iconKey: 'football',
    progressPermille: 416,
    remainingMinor: 1750,
  ),
);

const _request = MoneyRequest(id: 'q1', amountMinor: 1200, note: 'Kiosk');

final _history = {
  kidId: [
    MoneyBooking(
      id: 't3',
      amountMinor: -1200,
      reason: MoneyReason.payout,
      note: 'Kiosk',
      bookedOn: DateTime(2026, 11, 28),
    ),
    MoneyBooking(
      id: 't2',
      amountMinor: 2000,
      reason: MoneyReason.gift,
      note: 'Oma',
      bookedOn: DateTime(2026, 11, 20),
    ),
    MoneyBooking(
      id: 't1',
      amountMinor: 500,
      reason: MoneyReason.allowance,
      bookedOn: DateTime(2026, 11, 14),
    ),
  ],
};

FakePocketMoneyRepository _money({
  MoneyAccount? anna,
  bool onWall = false,
  bool kiosk = false,
}) => FakePocketMoneyRepository(
  accounts: {kidId: anna ?? _anna(), _ben: _benAccount()},
  children: {kidId, _ben},
  history: _history,
  onWall: onWall,
  kiosk: kiosk,
);

/// A server that announces everything but pocket money: an older release.
AppConfig _olderServer() => AppConfig(
  environment: 'test',
  supabaseUrl: 'https://example.org',
  supabasePublishableKey: 'demo',
  server: ServerInfo(
    supabaseUrl: Uri.parse('https://example.org'),
    publishableKey: 'demo',
    apiVersion: 1,
    minAppVersion: '1.0.0',
  ),
);

ProviderContainer? _running;

/// A test of the whole app: unmounted at its end, as a shared device keeps a timer.
void _tw(String name, Future<void> Function(WidgetTester t) body) {
  testWidgets(name, (t) async {
    await body(t);
    final container = _running;
    _running = null;
    if (container != null) await unmountApp(t, container);
  });
}

Future<ProviderContainer> _pump(
  WidgetTester t, {
  FakePocketMoneyRepository? money,
  FakeTasksApi? api,
  bool on = true,
  DeviceInfo? current,
  FakeNoticesRepository? notices,
  AppConfig? appConfig,
  HouseholdSettingsRepository? settings,
  FakeNotificationScheduler? notifications,
  FakeBoardRepository? board,
  Size size = const Size(900, 2400),
  Locale locale = const Locale('de'),
  String? route,
  List<Override> extra = const [],
}) async {
  final c = await pumpApp(
    t,
    locale: locale,
    size: size,
    tasks: api,
    notices: notices,
    board: board,
    overrides: [
      ...baseOverrides(
        identity: FakeIdentityRepository(
          current: current ?? device(),
          members: _members,
        ),
        appConfig: appConfig,
        notifications: notifications,
      ),
      householdSettingsRepositoryProvider.overrideWithValue(
        settings ?? DemoHouseholdSettingsRepository(pocketMoney: on),
      ),
      if (money != null) pocketMoneyRepositoryProvider.overrideWithValue(money),
      ...extra,
    ],
  );
  _running = c;
  if (route != null) {
    c.read(routerProvider).go(route);
    await t.pumpAndSettle();
  }
  return c;
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> _key(WidgetTester t, String key) =>
    _tap(t, find.byKey(ValueKey(key)));

/// Types [amount] on the number pad that [field] opens and closes it with Fertig.
Future<void> _amount(WidgetTester t, String field, String amount) async {
  await _key(t, field);
  // Whatever the pad starts with goes first.
  for (var i = 0; i < 12; i++) {
    await t.tap(
      find.byKey(const ValueKey('amount-pad-back')),
      warnIfMissed: false,
    );
  }
  await t.pump();
  for (final k in amount.split('')) {
    await t.tap(find.byKey(ValueKey('amount-pad-$k')));
    await t.pump();
  }
  await _key(t, 'amount-pad-done');
}

SettingsEnv _env(ProviderContainer c) {
  final sub = c.listen(settingsEnvProvider, (_, _) {});
  addTearDown(sub.close);
  return sub.read();
}

Future<void> _choose(WidgetTester t, String who) async {
  final exit = find.byKey(const ValueKey('acting-exit'));
  if (exit.evaluate().isNotEmpty) await _tap(t, exit);
  await _key(t, 'kid-pick-$who');
}

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// The wall's week board with the family, for the simple view on the wall.
WeekBoard _wallBoard() {
  final today = testNow();
  final day = DateTime(today.year, today.month, today.day);
  final monday = day.subtract(Duration(days: today.weekday - 1));
  return WeekBoard.fromJson({
    'week_start': _iso(monday),
    'today': _iso(today),
    'generated_at': today.toUtc().toIso8601String(),
    'members': [
      {
        'id': guardianId,
        'display_name': 'Papa',
        'color': '#2E7D6B',
        'kind': 'adult',
      },
      {
        'id': kidId,
        'display_name': 'Anna',
        'color': '#FF8800',
        'kind': 'child',
      },
      {'id': _ben, 'display_name': 'Ben', 'color': '#1D4E89', 'kind': 'child'},
    ],
    'presence': <Map<String, dynamic>>[],
    'timetables': <Map<String, dynamic>>[],
    'days': [
      for (var i = 0; i < 7; i++)
        {
          'date': _iso(monday.add(Duration(days: i))),
          'events': <Map<String, dynamic>>[],
          'busy_until': <Map<String, dynamic>>[],
          'school': <Map<String, dynamic>>[],
        },
    ],
    'open_tasks': <Map<String, dynamic>>[],
    'shopping_count': 0,
  });
}

void main() {
  group('the parents\' side', () {
    _tw('the overview lists each child with balance, request and goal', (
      t,
    ) async {
      await _pump(
        t,
        money: _money(anna: _anna(request: _request)),
        route: Routes.pocketMoney,
      );
      expect(find.byKey(const ValueKey('money-child-$kidId')), findsOneWidget);
      expect(find.byKey(const ValueKey('money-child-$_ben')), findsOneWidget);
      expect(
        find.text('CHF${_nb}35.50'),
        findsNothing,
        reason: 'German: 35,50',
      );
      expect(find.text('35,50${_nb}CHF'), findsOneWidget);
      expect(
        find.text(_de.pocketMoneyRequestLine('Anna', '12${_nb}CHF')),
        findsOneWidget,
      );
      expect(find.text('Lego-Set'), findsOneWidget);
      expect(
        find.text(_de.pocketMoneyGoalLeft('9,50${_nb}CHF')),
        findsOneWidget,
      );
      // No points anywhere on the module's pages.
      expect(find.textContaining('Punkt'), findsNothing);
    });

    _tw('a child\'s account: rule, request, goal and plain words', (t) async {
      final money = _money(anna: _anna(request: _request));
      await _pump(t, money: money, route: Routes.pocketMoneyChild(kidId));
      expect(find.text('35,50${_nb}CHF'), findsOneWidget);
      expect(find.byKey(const ValueKey('money-request')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('money-request-approve')),
        findsOneWidget,
      );
      expect(find.text(_de.pocketMoneyWordPayoutFor('Kiosk')), findsOneWidget);
      expect(find.text(_de.pocketMoneyWordGiftFrom('Oma')), findsOneWidget);
      expect(find.text(_de.pocketMoneyWordAllowance), findsOneWidget);
      expect(find.byKey(const ValueKey('money-book')), findsOneWidget);
      expect(find.byKey(const ValueKey('money-rule-edit')), findsOneWidget);
      expect(money.named('history').map((c) => c.args['profile']), [kidId]);
    });

    _tw('a gift is booked, and a retry sends the same key', (t) async {
      final money = _money()..failOnce['book'] = const NetworkFailure();
      await _pump(t, money: money, route: Routes.pocketMoneyChild(kidId));
      await _key(t, 'money-book');
      await _amount(t, 'money-book-amount', '20');
      await t.enterText(find.byKey(const ValueKey('money-book-note')), 'Oma');
      await _key(t, 'money-book-save');
      // The answer was lost: the sheet stays with what was entered.
      expect(find.byKey(const ValueKey('money-book-problem')), findsOneWidget);
      await _key(t, 'money-book-save');
      expect(find.byKey(const ValueKey('money-book-save')), findsNothing);
      final books = money.named('book');
      expect(books, hasLength(2));
      expect(books[0].args['key'], books[1].args['key']);
      expect(books[1].args['reason'], MoneyReason.gift);
      expect(books[1].args['amount'], 2000);
      expect(books[1].args['note'], 'Oma');
      expect(money.account(kidId)!.balance, 5550);
      // A new sheet is a new booking with a key of its own.
      await _key(t, 'money-book');
      await _amount(t, 'money-book-amount', '1');
      await _key(t, 'money-book-save');
      expect(money.named('book').last.args['key'], isNot(books[0].args['key']));
    });

    _tw('each reason a parent books', (t) async {
      final money = _money();
      await _pump(t, money: money, route: Routes.pocketMoneyChild(kidId));
      for (final reason in [
        MoneyReason.payout,
        MoneyReason.purchase,
        MoneyReason.adjustment,
        MoneyReason.opening,
      ]) {
        await _key(t, 'money-book');
        await _key(t, 'money-reason-${reason.name}');
        await _amount(t, 'money-book-amount', '2');
        if (reason == MoneyReason.adjustment) {
          // A correction needs its note.
          await _key(t, 'money-book-save');
          expect(find.text(_de.pocketMoneyNoteRequired), findsOneWidget);
          await t.enterText(
            find.byKey(const ValueKey('money-book-note')),
            'Falsch gezählt',
          );
        }
        await _key(t, 'money-book-save');
        expect(money.named('book').last.args['reason'], reason);
      }
      expect(money.named('book').map((c) => c.args['amount']), [
        200,
        200,
        200,
        200,
      ]);
      // The opening balance once: it is in the history now.
      await _key(t, 'money-book');
      expect(find.byKey(const ValueKey('money-reason-opening')), findsNothing);
    });

    _tw('a payout above the balance is refused before it is sent', (t) async {
      final money = _money(anna: _anna(balance: 500));
      await _pump(t, money: money, route: Routes.pocketMoneyChild(kidId));
      await _key(t, 'money-book');
      await _key(t, 'money-reason-payout');
      await _key(t, 'money-book-amount');
      for (final k in '10'.split('')) {
        await t.tap(find.byKey(ValueKey('amount-pad-$k')));
        await t.pump();
      }
      expect(
        find.text(_de.pocketMoneyBelowZero('Anna', '5${_nb}CHF')),
        findsOneWidget,
      );
      expect(money.named('book'), isEmpty);
    });

    _tw('the allowance is set weekly, then paused', (t) async {
      final money = _money();
      await _pump(t, money: money, route: Routes.pocketMoneyChild(kidId));
      await _key(t, 'money-rule-edit');
      await _amount(t, 'money-rule-amount', '7');
      await _key(t, 'money-rule-weekday-3');
      await _key(t, 'money-rule-save');
      final save = money.named('saveRule').single.args;
      expect(save['amount'], 700);
      expect(save['cadence'], MoneyCadence.weekly);
      expect(save['weekday'], 3);
      expect(
        save['startsOn'],
        DateTime(2026, 11),
        reason: 'an existing rule keeps its start',
      );
      await _key(t, 'money-rule-pause');
      expect(money.named('pauseRule').single.args['paused'], isTrue);
      expect(find.text(_de.pocketMoneyRuleResume), findsOneWidget);
    });

    _tw('a monthly rule on the last day', (t) async {
      final money = _money();
      await _pump(t, money: money, route: Routes.pocketMoneyChild(_ben));
      await _key(t, 'money-rule-edit');
      await _amount(t, 'money-rule-amount', '20');
      await t.tap(find.text(_de.pocketMoneyRuleMonthlyLabel));
      await t.pumpAndSettle();
      await _key(t, 'money-rule-month-day');
      await t.tap(find.text(_de.pocketMoneyRuleLastDay).last);
      await t.pumpAndSettle();
      await _key(t, 'money-rule-save');
      final save = money.named('saveRule').single.args;
      expect(save['cadence'], MoneyCadence.monthly);
      expect(save['monthLast'], isTrue);
      expect(save['amount'], 2000);
    });
  });

  group('a request and its decision', () {
    AppNotice requestNotice() => AppNotice(
      key: 'money_request:q1',
      kind: NoticeKind.moneyRequest,
      name: 'Anna',
      profileId: kidId,
      at: DateTime(2026, 12, 3),
      data: const {
        'request_id': 'q1',
        'amount_minor': 1200,
        'currency': 'CHF',
        'note': 'Kiosk',
      },
    );

    _tw('the child asks; more than it has is refused kindly', (t) async {
      final money = _money(anna: _anna(balance: 1000));
      await _pump(
        t,
        money: money,
        route: Routes.pocketMoneyChild(kidId),
        current: device(profileId: kidId),
      );
      expect(find.byKey(const ValueKey('money-book')), findsNothing);
      expect(find.byKey(const ValueKey('money-rule-edit')), findsNothing);
      await _key(t, 'money-ask');
      await t.tap(find.byKey(const ValueKey('amount-pad-1')));
      await t.tap(find.byKey(const ValueKey('amount-pad-2')));
      await t.pump();
      expect(
        find.text(_de.pocketMoneyAskTooMuch('10${_nb}CHF')),
        findsOneWidget,
      );
      await t.tap(find.byKey(const ValueKey('amount-pad-back')));
      await t.pump();
      await _key(t, 'amount-pad-done');
      await t.enterText(find.byKey(const ValueKey('money-ask-note')), 'Kiosk');
      await _key(t, 'money-ask-send');
      expect(money.named('request').single.args, {
        'actor': kidId,
        'amount': 100,
        'note': 'Kiosk',
      });
      // One open request, which the child may take back.
      expect(find.byKey(const ValueKey('money-ask')), findsNothing);
      await _key(t, 'money-request-withdraw');
      expect(money.named('withdraw'), hasLength(1));
      expect(find.byKey(const ValueKey('money-ask')), findsOneWidget);
    });

    _tw('Heute shows the request; Auszahlen needs the PIN on a shared device', (
      t,
    ) async {
      final money = _money(anna: _anna(request: _request));
      final c = await _pump(
        t,
        money: money,
        current: device(deviceClass: DeviceClass.shared, profileId: null),
        notices: FakeNoticesRepository([requestNotice()]),
      );
      c.read(actingProfileProvider.notifier).select(guardianId);
      await t.pumpAndSettle();
      expect(
        find.text(
          _de.todayNoticeMoneyRequestNote('Anna', '12${_nb}CHF', 'Kiosk'),
        ),
        findsOneWidget,
      );
      await _tap(t, find.text(_de.pocketMoneyNoticeDecide));
      await _key(t, 'money-decide-approve');
      // The step-up of a reward's approval: the PIN first, nothing sent yet.
      expect(find.byType(PinPadDialog), findsOneWidget);
      expect(money.named('decide'), isEmpty);
    });

    _tw('approving on a personal phone books the payout', (t) async {
      final money = _money(anna: _anna(request: _request));
      await _pump(
        t,
        money: money,
        notices: FakeNoticesRepository([requestNotice()]),
      );
      await _tap(t, find.text(_de.pocketMoneyNoticeDecide));
      await _key(t, 'money-decide-approve');
      expect(money.named('decide').single.args, {
        'request': 'q1',
        'approve': true,
        'reason': null,
      });
      expect(money.account(kidId)!.balance, 2350);
      expect(money.account(kidId)!.request, isNull);
    });

    _tw('declining asks for the reason the child reads', (t) async {
      final money = _money(anna: _anna(request: _request));
      await _pump(t, money: money, route: Routes.pocketMoneyChild(kidId));
      await _key(t, 'money-request-decline');
      final send = find.byKey(const ValueKey('money-decline-send'));
      expect(t.widget<FilledButton>(send).onPressed, isNull);
      await t.enterText(
        find.byKey(const ValueKey('money-decline-reason')),
        'Erst am Samstag',
      );
      await t.pump();
      await _tap(t, send);
      expect(money.named('decide').single.args, {
        'request': 'q1',
        'approve': false,
        'reason': 'Erst am Samstag',
      });
    });

    _tw('the child reads the decision on its home, and puts it away', (
      t,
    ) async {
      final notices = FakeNoticesRepository([
        AppNotice(
          key: 'money_decided:q1',
          kind: NoticeKind.moneyDecided,
          name: 'Papa',
          at: DateTime(2026, 12, 3),
          data: const {
            'request_id': 'q1',
            'status': 'declined',
            'amount_minor': 1200,
            'currency': 'CHF',
            'reason': 'Erst am Samstag',
          },
        ),
      ]);
      await _pump(
        t,
        money: _money(),
        notices: notices,
        current: device(
          deviceClass: DeviceClass.shared,
          register: UiRegister.kid,
          profileId: null,
        ),
      );
      await _choose(t, kidId);
      expect(
        find.text(
          _de.pocketMoneyDecidedNo('Papa', '12${_nb}CHF', 'Erst am Samstag'),
        ),
        findsOneWidget,
      );
      await _key(t, 'kid-money-decision-seen');
      expect(notices.dismissed.single, (actor: kidId, key: 'money_decided:q1'));
      expect(find.byKey(const ValueKey('kid-money-decision')), findsNothing);
    });
  });

  group('the kid register', () {
    DeviceInfo tablet() => device(
      deviceClass: DeviceClass.shared,
      register: UiRegister.kid,
      profileId: null,
    );

    _tw('Mein Tag: the tile comes after the meal, never above the day', (
      t,
    ) async {
      await _pump(t, money: _money(), current: tablet());
      await _choose(t, kidId);
      final tile = find.byKey(const ValueKey('kid-money-tile'));
      expect(tile, findsOneWidget);
      expect(find.byType(KidTodayPage), findsOneWidget);
      final greeting = t.getTopLeft(find.byKey(const ValueKey('kid-greeting')));
      final meal = find.byType(KidMealCard);
      final top = t.getTopLeft(tile).dy;
      expect(top, greaterThan(greeting.dy));
      if (meal.evaluate().isNotEmpty) {
        expect(top, greaterThan(t.getTopLeft(meal).dy));
      }
      expect(find.text('35,50${_nb}CHF'), findsOneWidget);
      expect(
        find.text(_de.pocketMoneyGoalLeft('9,50${_nb}CHF')),
        findsOneWidget,
      );
    });

    _tw('the simple view: the larger tile at the end of today', (t) async {
      await _pump(t, money: _money(), current: tablet());
      await _choose(t, _ben);
      expect(find.byType(KidSimpleHome), findsOneWidget);
      final tile = find.byKey(const ValueKey('kid-money-tile'));
      expect(tile, findsOneWidget);
      expect(t.widget<KidMoneyTile>(find.byType(KidMoneyTile)).large, isTrue);
      final events = find.byType(KidEventsSection);
      if (events.evaluate().isNotEmpty) {
        expect(t.getTopLeft(tile).dy, greaterThan(t.getTopLeft(events).dy));
      }
    });

    _tw('a child never asks for a sibling\'s account', (t) async {
      final money = _money();
      final c = await _pump(t, money: money, current: tablet());
      await _choose(t, kidId);
      c.read(routerProvider).go(Routes.pocketMoneyChild(_ben));
      await t.pumpAndSettle();
      expect(find.text(_de.pocketMoneyNoAccount), findsOneWidget);
      expect(money.named('accounts').map((c) => c.args['actor']).toSet(), {
        kidId,
      });
      expect(
        money.named('history').where((c) => c.args['profile'] == _ben),
        isEmpty,
      );
      expect(find.text('Fussball'), findsNothing);
      // Not even the sibling's name: the page is titled for pocket money only.
      expect(find.text('Ben'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text(_de.modulePocketMoneyName),
        ),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
    });

    _tw('the goal is set by the child itself, with a picture', (t) async {
      final money = _money();
      await _pump(
        t,
        money: money,
        current: device(profileId: kidId),
        route: Routes.pocketMoneyChild(kidId),
      );
      await _key(t, 'money-goal-edit');
      await t.enterText(find.byKey(const ValueKey('money-goal-title')), 'Velo');
      await _amount(t, 'money-goal-price', '300');
      await _key(t, 'money-goal-icon-bicycle');
      await _key(t, 'money-goal-save');
      expect(money.named('saveGoal').single.args, {
        'actor': kidId,
        'profile': null,
        'title': 'Velo',
        'price': 30000,
        'icon': 'bicycle',
      });
      expect(find.text('Velo'), findsOneWidget);
      // And closed again.
      await _key(t, 'money-goal-edit');
      await _key(t, 'money-goal-close');
      await _key(t, 'money-goal-close-confirm');
      expect(money.named('closeGoal').single.args['profile'], isNull);
      expect(find.text(_de.pocketMoneyGoalNone), findsOneWidget);
    });

    _tw('a reached goal celebrates once, then offers the payout', (t) async {
      final reached = _anna(
        balance: 4600,
        goal: SavingsGoal(
          id: 'g-anna',
          title: 'Lego-Set',
          priceMinor: 4500,
          iconKey: 'gift',
          reachedAt: DateTime(2026, 12, 3),
          progressPermille: 1000,
          remainingMinor: 0,
        ),
      );
      final money = _money(anna: reached);
      final c = await _pump(t, money: money, current: tablet());
      await _choose(t, kidId);
      expect(find.byType(GoalCelebration), findsOneWidget);
      expect(find.text(_de.pocketMoneyGoalCheer('Lego-Set')), findsOneWidget);
      await _key(t, 'money-goal-celebration-later');
      expect(find.byType(GoalCelebration), findsNothing);
      // Back on the home, and the accounts read again: no second celebration.
      c.invalidate(moneyAccountsProvider);
      await t.pumpAndSettle();
      await _choose(t, _ben);
      await _choose(t, kidId);
      expect(find.byType(GoalCelebration), findsNothing);
    });

    _tw('asking from the celebration starts with the goal\'s price', (t) async {
      final money = _money(
        anna: _anna(
          balance: 4600,
          goal: SavingsGoal(
            id: 'g-x',
            title: 'Lego-Set',
            priceMinor: 4500,
            reachedAt: DateTime(2026, 12, 3),
            progressPermille: 1000,
            remainingMinor: 0,
          ),
        ),
      );
      await _pump(t, money: money, current: tablet());
      await _choose(t, kidId);
      await _key(t, 'money-goal-celebration-ask');
      expect(find.byKey(const ValueKey('amount-pad-display')), findsOneWidget);
      await _key(t, 'amount-pad-done');
      await _key(t, 'money-ask-send');
      expect(money.named('request').single.args['amount'], 4500);
    });

    _tw('the wall: only the goal\'s bar, without any amount', (t) async {
      final money = _money(onWall: true, kiosk: true);
      await _pump(
        t,
        money: money,
        board: FakeBoardRepository(_wallBoard()),
        current: device(
          deviceClass: DeviceClass.kiosk,
          register: UiRegister.kiosk,
          profileId: null,
        ),
      );
      await t.tap(
        find.descendant(
          of: find.byType(PresenceRows),
          matching: find.text('Ben'),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byType(KidSimpleHome), findsOneWidget);
      await t.scrollUntilVisible(
        find.byKey(const ValueKey('kid-money-wall')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const ValueKey('kid-money-wall')), findsOneWidget);
      expect(find.text('Fussball'), findsOneWidget);
      expect(find.textContaining('CHF'), findsNothing);
      expect(find.byKey(const ValueKey('kid-money-tile')), findsNothing);
    });
  });

  group('off, or not there', () {
    _tw('switched off: no fetch, no tile, no group, no page', (t) async {
      final api = FakeTasksApi();
      final c = await _pump(
        t,
        api: api,
        on: false,
        current: device(
          deviceClass: DeviceClass.shared,
          register: UiRegister.kid,
          profileId: null,
        ),
      );
      await _choose(t, kidId);
      expect(find.byKey(const ValueKey('kid-money-tile')), findsNothing);
      c.read(routerProvider).go(Routes.pocketMoney);
      await t.pumpAndSettle();
      expect(find.text(_de.pocketMoneyIntro), findsNothing, reason: 'no page');
      expect(
        c.read(routerProvider).routerDelegate.currentConfiguration.uri.path,
        isNot(Routes.pocketMoney),
      );
      c.read(routerProvider).go(Routes.pocketMoneyChild(kidId));
      await t.pumpAndSettle();
      expect(
        c.read(routerProvider).routerDelegate.currentConfiguration.uri.path,
        isNot(startsWith(Routes.pocketMoney)),
        reason: 'no page of a child either',
      );
      expect(api.named('pocket_money'), isEmpty);
      expect(api.named('pocket_money_history'), isEmpty);
      final env = _env(c);
      expect(visibleGroups(env), isNot(contains(SettingsGroup.pocketMoney)));
    });

    _tw('an older server: nothing, though it has no switch', (t) async {
      final api = FakeTasksApi();
      final c = await _pump(
        t,
        api: api,
        appConfig: _olderServer(),
        route: Routes.settings,
        settings: _WithoutPocketMoney(),
      );
      expect(
        find.byKey(const ValueKey('settings-group-pocketMoney')),
        findsNothing,
      );
      c.read(routerProvider).go(Routes.pocketMoneyChild(kidId));
      await t.pumpAndSettle();
      expect(api.named('pocket_money'), isEmpty);
      expect(
        c.read(routerProvider).routerDelegate.currentConfiguration.uri.path,
        isNot(startsWith(Routes.pocketMoney)),
        reason: 'no route',
      );
      expect(c.read(pocketMoneyOnProvider), isFalse);
    });

    _tw('a link opened while the settings load reaches its page', (t) async {
      final settings = _SlowSettings();
      final c = await _pump(t, money: _money(), settings: settings);
      c.read(routerProvider).go(Routes.pocketMoney);
      await t.pumpAndSettle();
      String path() =>
          c.read(routerProvider).routerDelegate.currentConfiguration.uri.path;
      expect(path(), Routes.pocketMoney, reason: 'the route exists meanwhile');
      expect(find.text(_de.pocketMoneyIntro), findsNothing, reason: 'it waits');
      settings.done.complete();
      await t.pumpAndSettle();
      expect(path(), Routes.pocketMoney);
      expect(find.text(_de.pocketMoneyIntro), findsOneWidget);
    });

    _tw('the same link goes home once the settings say it is off', (t) async {
      final settings = _SlowSettings(on: false);
      final c = await _pump(t, money: _money(), settings: settings);
      c.read(routerProvider).go(Routes.pocketMoney);
      await t.pumpAndSettle();
      settings.done.complete();
      await t.pumpAndSettle();
      expect(
        c.read(routerProvider).routerDelegate.currentConfiguration.uri.path,
        isNot(startsWith(Routes.pocketMoney)),
      );
      expect(find.text(_de.pocketMoneyIntro), findsNothing);
    });

    _tw('an older server: no tile for a child', (t) async {
      final api = FakeTasksApi();
      await _pump(
        t,
        api: api,
        appConfig: _olderServer(),
        settings: _WithoutPocketMoney(),
        current: device(
          deviceClass: DeviceClass.shared,
          register: UiRegister.kid,
          profileId: null,
        ),
      );
      await _choose(t, kidId);
      expect(find.byKey(const ValueKey('kid-money-tile')), findsNothing);
      expect(api.named('pocket_money'), isEmpty);
    });

    _tw('on: the group, its rows and the search find it', (t) async {
      final c = await _pump(t, money: _money(), route: Routes.settings);
      expect(
        find.byKey(const ValueKey('settings-group-pocketMoney')),
        findsOneWidget,
      );
      final env = _env(c);
      final rows = [
        for (final s in visibleSections(SettingsGroup.pocketMoney, env))
          ...s.items.map((i) => i.rowId),
      ];
      expect(rows, [
        'pocketMoney',
        'pocket_money.currency',
        'pocket_money.allow_advance',
        'pocket_money.on_wall',
      ]);
      final hits = settingsSearchIndex(_de, env.copyWith(advanced: true));
      for (final row in rows) {
        expect(
          hits.any(
            (h) => h.group == SettingsGroup.pocketMoney && h.item?.rowId == row,
          ),
          isTrue,
          reason: row,
        );
      }
      expect(
        hits.any((h) => h.item?.rowId == 'notify.pocket_money_request'),
        isTrue,
      );
    });
  });

  group('notifications while the app runs', () {
    tearDown(() {
      TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      );
    });

    AppNotice request() => AppNotice(
      key: 'money_request:q1',
      kind: NoticeKind.moneyRequest,
      name: 'Anna',
      profileId: kidId,
      at: DateTime(2026, 12, 3),
      data: const {
        'request_id': 'q1',
        'amount_minor': 1200,
        'currency': 'CHF',
        'note': null,
      },
    );

    _tw('a parent\'s phone: a banner in front, a notification out of sight', (
      t,
    ) async {
      final notices = FakeNoticesRepository();
      final scheduler = FakeNotificationScheduler();
      final c = await _pump(
        t,
        money: _money(anna: _anna(request: _request)),
        notices: notices,
        notifications: scheduler,
      );
      // What is there at the start is on the cards, not announced.
      expect(scheduler.shown, isEmpty);
      notices.add(request());
      c.invalidate(noticesProvider);
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('pocket-money-money_request:q1')),
        findsOneWidget,
      );
      expect(scheduler.shown, isEmpty);

      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      notices.add(
        AppNotice(
          key: 'money_request:q2',
          kind: NoticeKind.moneyRequest,
          name: 'Ben',
          profileId: _ben,
          at: DateTime(2026, 12, 3),
          data: const {
            'request_id': 'q2',
            'amount_minor': 500,
            'currency': 'CHF',
            'note': 'Glace',
          },
        ),
      );
      c.invalidate(noticesProvider);
      await t.pumpAndSettle();
      expect(
        scheduler.shown.single.title,
        _de.pocketMoneyNotifyRequestTitle('Ben', '5${_nb}CHF'),
      );
      expect(scheduler.shown.single.body, _de.pocketMoneyRequestNote('Glace'));
    });

    _tw('a child\'s phone: the answer to its request', (t) async {
      final notices = FakeNoticesRepository();
      final scheduler = FakeNotificationScheduler();
      final c = await _pump(
        t,
        money: _money(),
        notices: notices,
        notifications: scheduler,
        current: device(profileId: kidId),
      );
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      notices.add(
        AppNotice(
          key: 'money_decided:q1',
          kind: NoticeKind.moneyDecided,
          name: 'Papa',
          at: DateTime(2026, 12, 3),
          data: const {
            'request_id': 'q1',
            'status': 'approved',
            'amount_minor': 1200,
            'currency': 'CHF',
          },
        ),
      );
      c.invalidate(noticesProvider);
      await t.pumpAndSettle();
      expect(
        scheduler.shown.single.title,
        _de.pocketMoneyDecidedYes('Papa', '12${_nb}CHF'),
      );
    });

    // The allowance reminder as the phone plans it (specs/31 "The allowance"): only on
    // the child's own personal phone, only while `notify.pocket_money_booked` is on, and
    // gone from the plan once the module goes off or the rule is paused.
    group('the allowance reminder on the phone', () {
      // A rule since long ago, so that this week's Saturday is in the plan whatever day
      // the test runs.
      MoneyAccount account({bool paused = false}) => MoneyAccount(
        profileId: kidId,
        balanceMinor: 3550,
        currency: 'CHF',
        rule: AllowanceRule(
          id: 'r-anna',
          amountMinor: 500,
          cadence: MoneyCadence.weekly,
          weekday: DateTime.saturday,
          startsOn: DateTime(2000),
          paused: paused,
        ),
      );

      bool planned(FakeNotificationScheduler n) =>
          n.active.any((r) => r.title == _de.pocketMoneyNotifyAllowanceTitle);

      Future<(ProviderContainer, FakeNotificationScheduler)> phone(
        WidgetTester t, {
        DeviceInfo? current,
        bool on = true,
        bool booked = true,
        FakePocketMoneyRepository? money,
        List<Override> extra = const [],
      }) async {
        final n = FakeNotificationScheduler();
        final c = await _pump(
          t,
          money: money ?? _money(anna: account()),
          current: current ?? device(profileId: kidId),
          settings: _BookedSetting(on: on, booked: booked),
          notifications: n,
          extra: extra,
        );
        await t.pump(const Duration(seconds: 2));
        await t.pumpAndSettle();
        return (c, n);
      }

      _tw('the child\'s own phone plans it', (t) async {
        final (_, n) = await phone(t);
        expect(planned(n), isTrue);
      });

      _tw('not on a shared device with the child chosen', (t) async {
        final (_, shared) = await phone(
          t,
          current: device(
            deviceClass: DeviceClass.shared,
            register: UiRegister.kid,
            profileId: null,
          ),
        );
        await _choose(t, kidId);
        await t.pump(const Duration(seconds: 2));
        await t.pumpAndSettle();
        expect(planned(shared), isFalse);
      });

      _tw('not on a parent\'s phone', (t) async {
        final (_, n) = await phone(t, current: device());
        expect(planned(n), isFalse);
      });

      _tw('not while the child has switched it off', (t) async {
        final (_, n) = await phone(t, booked: false);
        expect(planned(n), isFalse);
      });

      _tw('not while pocket money is off', (t) async {
        final (_, n) = await phone(t, on: false);
        expect(planned(n), isFalse);
      });

      _tw('cancelled when the module goes off', (t) async {
        final (c, n) = await phone(
          t,
          extra: [
            moduleSwitchesProvider.overrideWith((ref) => ref.watch(_switches)),
          ],
        );
        expect(planned(n), isTrue);
        c.read(_switches.notifier).set({pocketMoneyModuleId: false});
        await t.pump(const Duration(seconds: 2));
        await t.pumpAndSettle();
        expect(planned(n), isFalse);
      });

      _tw('cancelled when the rule is paused', (t) async {
        final money = _money(anna: account());
        final (c, n) = await phone(t, money: money);
        expect(planned(n), isTrue);
        await money.pauseRule(
          actor: guardianId,
          profileId: kidId,
          paused: true,
        );
        // The realtime invalidation a booking's broadcast brings.
        c.invalidate(moneyAccountsProvider);
        await t.pump(const Duration(seconds: 2));
        await t.pumpAndSettle();
        expect(planned(n), isFalse);
      });
    });

    test('the allowance day comes in the morning of each due day', () {
      final rule = AllowanceRule(
        id: 'r',
        amountMinor: 500,
        cadence: MoneyCadence.weekly,
        weekday: DateTime.saturday,
        startsOn: DateTime(2026, 11),
      );
      // Saturday 5 December, 09:00: today's morning is past.
      final reminders = allowanceReminders(
        rule: rule,
        currency: 'CHF',
        now: DateTime(2026, 12, 5, 9),
        title: 'Sackgeld-Tag',
        body: (amount) => 'Heute $amount',
        locale: 'de_CH',
        channel: _channel,
      );
      expect(reminders.map((r) => r.when), [DateTime(2026, 12, 12, 7, 30)]);
      expect(reminders.single.body, 'Heute CHF${_nb}5');
      final paused = AllowanceRule(
        id: 'r',
        amountMinor: 500,
        cadence: MoneyCadence.weekly,
        weekday: DateTime.saturday,
        startsOn: DateTime(2026, 11),
        paused: true,
      );
      expect(
        allowanceReminders(
          rule: paused,
          currency: 'CHF',
          now: DateTime(2026, 12, 5, 6),
          title: '',
          body: (a) => a,
          locale: 'de',
          channel: _channel,
        ),
        isEmpty,
      );
    });
  });

  group('reading it', () {
    _tw('a screen reader hears "35 Franken 50"', (t) async {
      final semantics = t.ensureSemantics();
      await _pump(
        t,
        money: _money(),
        route: Routes.pocketMoneyChild(kidId),
        locale: const Locale('de', 'CH'),
      );
      expect(find.bySemanticsLabel(RegExp('35 Franken 50')), findsWidgets);
      expect(
        find.bySemanticsLabel(RegExp('5 Franken jeden Samstag')),
        findsWidgets,
      );
      // No amount is spelled out as symbol and digits.
      expect(find.bySemanticsLabel(RegExp(r'CHF|\d[.,]\d')), findsNothing);
      semantics.dispose();
    });

    _tw('a narrow phone with large text', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await _pump(
        t,
        money: _money(anna: _anna(request: _request)),
        size: const Size(320, 640),
        route: Routes.pocketMoneyChild(kidId),
      );
      expect(t.takeException(), isNull);
      await _key(t, 'money-book');
      expect(t.takeException(), isNull);
      await _key(t, 'money-book-amount');
      expect(t.takeException(), isNull);
    });
  });
}

/// A catalogue of a server older than pocket money: no switch, no setting.
class _WithoutPocketMoney extends DemoHouseholdSettingsRepository {
  @override
  Future<Result<List<SettingEntry>>> all() async {
    final rows = (await super.all()).unwrap();
    return Ok([
      for (final r in rows)
        if (!r.key.contains('pocket_money')) r,
    ]);
  }
}

/// The family's switches, changed while the app runs.
final _switches = NotifierProvider<_Switches, Map<String, bool>>(_Switches.new);

class _Switches extends Notifier<Map<String, bool>> {
  @override
  Map<String, bool> build() => const {pocketMoneyModuleId: true};

  void set(Map<String, bool> value) => state = value;
}

/// The demo's catalogue with pocket money [on], and the child's own
/// `notify.pocket_money_booked` set to [booked].
class _BookedSetting extends DemoHouseholdSettingsRepository {
  _BookedSetting({required bool on, required this.booked})
    : super(pocketMoney: on);

  final bool booked;

  @override
  Future<Result<List<SettingEntry>>> all() async {
    final rows = (await super.all()).valueOrNull ?? const <SettingEntry>[];
    return Ok([
      ...rows,
      SettingEntry(
        key: 'notify.pocket_money_booked',
        scope: SettingScope.member,
        type: SettingType.boolean,
        constraints: const {},
        selfService: true,
        defaultValue: true,
        value: booked,
        isDefault: false,
        profileId: kidId,
      ),
    ]);
  }
}

/// The demo's catalogue, answered only once [done] completes: the settings still load.
class _SlowSettings extends DemoHouseholdSettingsRepository {
  _SlowSettings({bool on = true}) : super(pocketMoney: on);

  final done = Completer<void>();

  @override
  Future<Result<List<SettingEntry>>> all() async {
    await done.future;
    return super.all();
  }
}
