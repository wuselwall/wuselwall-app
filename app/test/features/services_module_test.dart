import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/core/error/failure.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/services/application/service_actions.dart';
import 'package:wuselwall/features/services/application/service_providers.dart';
import 'package:wuselwall/features/services/application/services_slots.dart';
import 'package:wuselwall/features/services/domain/service_models.dart';
import 'package:wuselwall/features/services/ui/services_page.dart';

import '../support/fake_trips.dart';
import '../support/fakes.dart';

// Wetter und Karten behind the family's switch (ADR-024, issue #352): with the module off
// nothing of it asks the server, and what reads it (the page, a trip's forecast, route, map
// or place search) gets nothing instead of an error.

const _openMeteo = ServiceProviderInfo(
  id: 'open-meteo',
  name: 'Open-Meteo',
  homepage: 'https://open-meteo.com',
  needsKey: false,
  cost: ServiceCost.free,
  capabilities: [ServiceCapability.forecast, ServiceCapability.geocode],
  receives: [ServiceReceives.coordinates, ServiceReceives.searchText],
  attribution: 'Open-Meteo',
);

const _meteoOn = ServiceProviderState(
  provider: 'open-meteo',
  enabled: true,
  capabilities: [ServiceCapability.forecast, ServiceCapability.geocode],
);

FakeServicesRepository _services() => FakeServicesRepository(
  catalogueList: [_openMeteo],
  states: const [_meteoOn],
  geocodeResult: const GeocodeResult(
    places: [GeoPlace(name: 'Olbia', country: 'IT', lat: 40.92, lon: 9.5)],
  ),
);

Future<ProviderContainer> _container(
  FakeServicesRepository services, {
  required Map<String, bool> modules,
}) async {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      ...baseOverrides(
        identity: FakeIdentityRepository(current: device()),
        services: services,
      ),
      moduleSwitchesProvider.overrideWithValue(modules),
    ],
  );
  addTearDown(container.dispose);
  await container.read(sessionStateProvider.future);
  return container;
}

void main() {
  group('the module off', () {
    test(
      'the catalogue and the states are empty without asking the server',
      () async {
        // Every call of this repository fails: an answer proves nobody asked.
        final services = _services()
          ..failure = const NetworkFailure(code: 'unreachable');
        final c = await _container(services, modules: {'services': false});

        expect(c.read(servicesOnProvider), isFalse);
        expect(await c.read(serviceCatalogueProvider.future), isEmpty);
        expect(await c.read(serviceStatesProvider.future), isEmpty);
        expect(await c.read(serviceSetupProvider.future), isEmpty);
        for (final capability in ServiceCapability.values) {
          expect(c.read(serviceOffersProvider(capability)), isFalse);
        }
      },
    );

    test('a place search finds nothing and asks nobody', () async {
      final services = _services();
      final c = await _container(services, modules: {'services': false});

      final result = await c.read(serviceActionsProvider).geocode('Olb');
      expect(result.unwrap().places, isEmpty);
      expect(services.geocoded, isEmpty);
    });

    test("a guardian's test asks nobody", () async {
      final services = _services();
      final c = await _container(services, modules: {'services': false});

      final result = await c.read(serviceActionsProvider).test('open-meteo');
      expect(result, isA<Ok<ServiceTestResult>>());
      expect(result.unwrap().ok, isFalse);
      expect(result.unwrap().error, 'service_off');
      expect(services.tested, isEmpty);
    });
  });

  group('the module on', () {
    test('reads and asks as before', () async {
      final services = _services();
      final c = await _container(services, modules: const {});

      expect(c.read(servicesOnProvider), isTrue);
      expect(await c.read(serviceSetupProvider.future), hasLength(1));
      expect(c.read(serviceOffersProvider(ServiceCapability.forecast)), isTrue);
      final result = await c.read(serviceActionsProvider).geocode('Olb');
      expect(result.unwrap().places.single.name, 'Olbia');
      expect(services.geocoded.single.q, 'Olb');
    });

    test(
      'the trips put their home place on the page while they are on',
      () async {
        final on = await _container(_services(), modules: const {});
        expect(on.read(slotProvider(servicesPageSectionSlot)), hasLength(1));
        final tripsOff = await _container(
          _services(),
          modules: {'trips': false},
        );
        expect(tripsOff.read(slotProvider(servicesPageSectionSlot)), isEmpty);
      },
    );
  });

  group('the page', () {
    Future<void> open(
      WidgetTester tester,
      FakeServicesRepository services,
      Map<String, bool> modules, {
      // Past the router: while the module is off the router has no such page
      // (ADR-024), and the page still guards itself.
      bool direct = false,
    }) async {
      final container = await pumpApp(
        tester,
        locale: const Locale('en'),
        size: const Size(390, 2400),
        overrides: [
          ...baseOverrides(
            identity: FakeIdentityRepository(current: device()),
            services: services,
            trips: FakeTripsRepository(),
          ),
          moduleSwitchesProvider.overrideWithValue(modules),
        ],
      );
      final router = container.read(routerProvider);
      if (direct) {
        unawaited(
          router.routerDelegate.navigatorKey.currentState!.push(
            MaterialPageRoute<void>(builder: (_) => const ServicesPage()),
          ),
        );
      } else {
        router.go(Routes.servicesSettings);
      }
      await tester.pumpAndSettle();
    }

    testWidgets('says it is not available while the module is off', (
      tester,
    ) async {
      final services = _services()
        ..failure = const NetworkFailure(code: 'unreachable');
      await open(tester, services, {'services': false}, direct: true);

      expect(
        find.text('Weather and maps are not available here.'),
        findsOneWidget,
      );
      expect(find.text('Open-Meteo'), findsNothing);
      expect(find.text('Try again'), findsNothing);
    });

    testWidgets('leaves the home place out while the trips are off', (
      tester,
    ) async {
      await open(tester, _services(), {'trips': false});

      expect(find.text('Open-Meteo'), findsOneWidget);
      expect(find.text('Set'), findsNothing);
    });

    testWidgets('shows the home place of the trips', (tester) async {
      await open(tester, _services(), const {});

      expect(find.text('Open-Meteo'), findsOneWidget);
      expect(find.text('Set'), findsOneWidget);
    });
  });
}
