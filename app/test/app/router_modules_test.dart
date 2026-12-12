// A module's pages exist only while it is on (ADR-024): the router takes them from the
// enabled modules, and a switch that changes while the app runs takes effect at once.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/home/ui/register_home_page.dart';
import 'package:wuselwall/features/shopping/ui/shopping_history_page.dart';
import 'package:wuselwall/features/trips/ui/trips_page.dart';

import '../support/fake_trips.dart';
import '../support/fakes.dart';

/// The family's switches, changed by the test while the app runs.
class _Switches extends Notifier<Map<String, bool>> {
  @override
  Map<String, bool> build() => const {};

  void set(String id, {required bool on}) => state = {...state, id: on};
}

final _switches = NotifierProvider<_Switches, Map<String, bool>>(_Switches.new);

Future<ProviderContainer> _app(
  WidgetTester t, {
  Map<String, bool> off = const {},
  List<Override> extra = const [],
}) async {
  final container = await pumpApp(
    t,
    overrides: [
      ...baseOverrides(
        identity: FakeIdentityRepository(current: device()),
        trips: FakeTripsRepository(),
      ),
      moduleSwitchesProvider.overrideWith((ref) => ref.watch(_switches)),
      ...extra,
    ],
  );
  for (final id in off.keys) {
    container.read(_switches.notifier).set(id, on: false);
  }
  await t.pumpAndSettle();
  return container;
}

String _location(ProviderContainer c) =>
    c.read(routerProvider).routerDelegate.currentConfiguration.uri.path;

void main() {
  group('the router takes the pages of the modules that are on', () {
    testWidgets('a module page opens while its module is on', (t) async {
      final c = await _app(t);
      c.read(routerProvider).go(Routes.trips);
      await t.pumpAndSettle();
      expect(find.byType(TripsPage), findsOneWidget);
      expect(_location(c), Routes.trips);
      expect(t.takeException(), isNull);
    });

    testWidgets('a link to a module that is off leads home, without an error', (
      t,
    ) async {
      final c = await _app(t, off: {'trips': false});
      c.read(routerProvider).go(Routes.tripPath('t1'));
      await t.pumpAndSettle();
      expect(find.byType(TripsPage), findsNothing);
      expect(find.byType(RegisterHomePage), findsOneWidget);
      expect(_location(c), Routes.home);
      expect(t.takeException(), isNull);
    });

    testWidgets('each module page of a module that is off leads home', (
      t,
    ) async {
      final c = await _app(
        t,
        off: {for (final m in familyModules) m.id: false},
      );
      for (final path in [
        Routes.shoppingHistory,
        Routes.shoppingTrip,
        Routes.recipes,
        Routes.schoolSetup,
        Routes.timetableEdit,
        Routes.timetableSetup,
        Routes.trips,
        Routes.tripDiscover,
        Routes.tripComparePath('t1'),
        Routes.servicesSettings,
        Routes.shortcuts,
      ]) {
        c.read(routerProvider).go(path);
        await t.pumpAndSettle();
        expect(_location(c), Routes.home, reason: path);
      }
      expect(t.takeException(), isNull);
    });

    testWidgets('a link nobody knows leads home too, without an error', (
      t,
    ) async {
      final c = await _app(t, off: {'trips': false});
      for (final path in [
        '/nowhere/at/all',
        '/setup/nothing',
        '/settings/x/y',
      ]) {
        c.read(routerProvider).go(path);
        await t.pumpAndSettle();
        expect(_location(c), Routes.home, reason: path);
        expect(find.byType(RegisterHomePage), findsOneWidget, reason: path);
      }
      expect(t.takeException(), isNull);
    });

    testWidgets('the links of pairing and of the settings still open', (
      t,
    ) async {
      final c = await _app(t);
      for (final path in [
        Routes.devicePair,
        Routes.settingsMembers,
        Routes.holidays,
        Routes.search,
      ]) {
        c.read(routerProvider).go(path);
        await t.pumpAndSettle();
        expect(_location(c), path, reason: path);
      }
      c.read(routerProvider).go('${Routes.devicePair}?kind=wall_display');
      await t.pumpAndSettle();
      expect(_location(c), Routes.devicePair);
      expect(t.takeException(), isNull);
    });

    testWidgets('signed out, an unknown link leads to the front door and an '
        'invitation\'s page still opens', (t) async {
      final c = await pumpApp(
        t,
        overrides: baseOverrides(
          identity: FakeIdentityRepository(),
          signedIn: false,
        ),
      );
      await t.pumpAndSettle();
      c.read(routerProvider).go('/nowhere/at/all');
      await t.pumpAndSettle();
      expect(_location(c), Routes.setup);
      c.read(routerProvider).go('/setup/nothing');
      await t.pumpAndSettle();
      expect(_location(c), Routes.setup);
      c.read(routerProvider).go(Routes.inviteCode);
      await t.pumpAndSettle();
      expect(_location(c), Routes.inviteCode);
      expect(t.takeException(), isNull);
    });

    testWidgets('a module left out of the app has no pages either', (t) async {
      final c = await _app(
        t,
        extra: [
          familyModulesProvider.overrideWithValue([
            for (final m in familyModules)
              if (m.id != 'shopping') m,
          ]),
        ],
      );
      c.read(routerProvider).go(Routes.shoppingHistory);
      await t.pumpAndSettle();
      expect(find.byType(ShoppingHistoryPage), findsNothing);
      expect(_location(c), Routes.home);
    });
  });

  group('a switch while the app runs', () {
    testWidgets('switching off moves the open page home, the router stays', (
      t,
    ) async {
      final c = await _app(t);
      final router = c.read(routerProvider);
      router.go(Routes.trips);
      await t.pumpAndSettle();
      expect(find.byType(TripsPage), findsOneWidget);

      c.read(_switches.notifier).set('trips', on: false);
      await t.pumpAndSettle();
      expect(find.byType(TripsPage), findsNothing);
      expect(_location(c), Routes.home);
      expect(identical(c.read(routerProvider), router), isTrue);
      expect(t.takeException(), isNull);

      // On again, the page is back.
      c.read(_switches.notifier).set('trips', on: true);
      await t.pumpAndSettle();
      router.go(Routes.trips);
      await t.pumpAndSettle();
      expect(find.byType(TripsPage), findsOneWidget);
    });

    testWidgets('a page pushed over home goes with its module', (t) async {
      final c = await _app(t);
      var closed = false;
      unawaited(
        c
            .read(routerProvider)
            .push<void>(Routes.shoppingHistory)
            .then((_) => closed = true),
      );
      await t.pumpAndSettle();
      expect(find.byType(ShoppingHistoryPage), findsOneWidget);

      c.read(_switches.notifier).set('shopping', on: false);
      await t.pumpAndSettle();
      expect(find.byType(ShoppingHistoryPage), findsNothing);
      expect(find.byType(RegisterHomePage), findsOneWidget);
      expect(closed, isTrue, reason: 'whoever pushed it hears it closed');
      expect(t.takeException(), isNull);
    });

    testWidgets('a core page pushed above a module page goes with it', (
      t,
    ) async {
      final c = await _app(t);
      final router = c.read(routerProvider);
      unawaited(router.push(Routes.trips));
      await t.pumpAndSettle();
      unawaited(router.push(Routes.search));
      await t.pumpAndSettle();

      c.read(_switches.notifier).set('trips', on: false);
      await t.pumpAndSettle();
      expect(find.byType(TripsPage), findsNothing);
      expect(_location(c), Routes.home);
      expect(find.byType(RegisterHomePage), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('switching another module keeps the page and its state', (
      t,
    ) async {
      final c = await _app(t);
      c.read(routerProvider).go(Routes.trips);
      await t.pumpAndSettle();
      final before = t.state(find.byType(TripsPage));

      c.read(_switches.notifier).set('tasks', on: false);
      await t.pumpAndSettle();
      expect(find.byType(TripsPage), findsOneWidget);
      expect(_location(c), Routes.trips);
      expect(identical(t.state(find.byType(TripsPage)), before), isTrue);
    });
  });

  group('routesMatch', () {
    GoRoute route(String path, [List<RouteBase> routes = const []]) => GoRoute(
      path: path,
      builder: (_, _) => const SizedBox(),
      routes: routes,
    );

    test('a parameter stands for one segment', () {
      final routes = [route('/trips'), route('/trips/:id/compare')];
      expect(routesMatch(routes, '/trips'), isTrue);
      expect(routesMatch(routes, '/trips/abc/compare'), isTrue);
      expect(routesMatch(routes, '/trips/abc'), isFalse);
      expect(routesMatch(routes, '/trips/abc/compare/more'), isFalse);
      expect(routesMatch(routes, '/shopping'), isFalse);
    });

    test('child routes extend their parent', () {
      final routes = [
        route('/school', [
          route('setup'),
          route(':id', [route('edit')]),
        ]),
      ];
      expect(routesMatch(routes, '/school/setup'), isTrue);
      expect(routesMatch(routes, '/school/x/edit'), isTrue);
      expect(routesMatch(routes, '/setup'), isFalse);
    });

    test('every module page is a page of its module only', () {
      for (final module in familyModules) {
        for (final other in familyModules) {
          if (other == module) continue;
          for (final route in module.routes.whereType<GoRoute>()) {
            expect(
              routesMatch(other.routes, route.path),
              isFalse,
              reason: '${route.path} of ${module.id} in ${other.id}',
            );
          }
        }
      }
    });
  });

  test('every module with pages declares them in its manifest', () {
    final withPages = {
      for (final FamilyModule m in familyModules)
        if (m.routes.isNotEmpty) m.id,
    };
    expect(
      withPages,
      containsAll(['shopping', 'meals', 'school', 'trips', 'services']),
    );
    expect(withPages, contains('assistants'));
  });
}
