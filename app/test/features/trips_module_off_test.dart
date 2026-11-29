import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/services/application/service_providers.dart';
import 'package:wuselwall/features/services/domain/service_models.dart';
import 'package:wuselwall/features/trips/application/trip_providers.dart';
import 'package:wuselwall/features/trips/application/trip_service_providers.dart';
import 'package:wuselwall/features/trips/domain/trip_functions.dart';
import 'package:wuselwall/features/trips/domain/trip_models.dart';

import '../support/fake_trips.dart';
import '../support/fakes.dart';

// The trips module switched off (ADR-024, issue #350): its providers answer their empty
// value without asking the server, and with the services module off the trip pages ask no
// service. Test data only.

final _now = DateTime(2027, 7, 12, 9);

final _running = Trip(
  id: 't1',
  title: 'Sardinien',
  stage: TripStage.fixed,
  lat: 40.92,
  lon: 9.5,
  startsOn: DateTime(2027, 7, 10),
  endsOn: DateTime(2027, 7, 19),
  currency: 'CHF',
);

/// Counts every read the providers make.
class _CountingTrips extends FakeTripsRepository {
  _CountingTrips()
    : super(
        trips: [_running],
        entries: const [
          TripEntry(id: 'e1', tripId: 't1', kind: EntryKind.note, title: 'x'),
        ],
        checks: const [
          TripCheck(id: 'k1', tripId: 't1', kind: CheckKind.pack, title: 'y'),
        ],
        homePlace: const TripHome(name: 'Zuhause', lat: 47.37, lon: 8.54),
      );

  var reads = 0;

  @override
  Future<Result<List<Trip>>> trips() {
    reads++;
    return super.trips();
  }

  @override
  Future<Result<List<TripEntry>>> entries() {
    reads++;
    return super.entries();
  }

  @override
  Future<Result<List<TripCombo>>> combos() {
    reads++;
    return super.combos();
  }

  @override
  Future<Result<List<TripCheck>>> checks() {
    reads++;
    return super.checks();
  }

  @override
  Future<Result<TripHome?>> home() {
    reads++;
    return super.home();
  }
}

FakeServicesRepository _services() => FakeServicesRepository(
  catalogueList: const [
    ServiceProviderInfo(
      id: 'open-meteo',
      name: 'Open-Meteo',
      homepage: 'https://open-meteo.com',
      needsKey: false,
      cost: ServiceCost.free,
      capabilities: [ServiceCapability.climate, ServiceCapability.forecast],
      receives: [ServiceReceives.coordinates],
      attribution: 'Open-Meteo',
    ),
  ],
  states: const [
    ServiceProviderState(
      provider: 'open-meteo',
      enabled: true,
      capabilities: [ServiceCapability.forecast, ServiceCapability.climate],
    ),
  ],
  forecastResult: Forecast(
    days: [
      for (var d = 8; d <= 25; d++)
        ForecastDay(
          date: DateTime(2027, 7, d),
          tmax: 30,
          tmin: 20,
          precipMm: 0,
          code: WeatherCode.clear,
        ),
    ],
    provider: 'open-meteo',
    attribution: 'a',
  ),
  climateResult: const Climate(months: []),
);

Future<ProviderContainer> _container({
  required FakeTripsRepository trips,
  FakeServicesRepository? services,
  Set<String> off = const {},
}) async {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      ...baseOverrides(
        identity: FakeIdentityRepository(current: device()),
        trips: trips,
        services: services,
        now: _now,
      ),
      moduleSwitchesProvider.overrideWithValue({
        for (final id in off) id: false,
      }),
    ],
  );
  addTearDown(container.dispose);
  await container.read(sessionStateProvider.future);
  return container;
}

void main() {
  group('trips switched off', () {
    test('every provider is empty and the server is not asked', () async {
      final trips = _CountingTrips();
      final c = await _container(trips: trips, off: {'trips'});

      expect(c.read(tripsOnProvider), isFalse);
      expect(c.read(tripsOfferedProvider), isFalse);
      expect(await c.read(tripsProvider.future), isEmpty);
      expect(await c.read(allTripEntriesProvider.future), isEmpty);
      expect(await c.read(allTripCombosProvider.future), isEmpty);
      expect(await c.read(allTripChecksProvider.future), isEmpty);
      expect(await c.read(tripHomeProvider.future), isNull);
      expect(await c.read(tripProvider('t1').future), isNull);
      expect(await c.read(tripPlanProvider('t1').future), isNull);
      expect(
        await c.read(
          tripWindowsProvider(const TripWindowsArgs(minDays: 7)).future,
        ),
        isEmpty,
      );
      final discovered = await c.read(
        tripDiscoverProvider(
          TripDiscoverArgs(
            from: DateTime(2027, 8),
            to: DateTime(2027, 8, 14),
            filters: const DiscoverFilters(),
            lang: 'de',
          ),
        ).future,
      );
      expect(discovered.places, isEmpty);

      // Today's card, its planning line and the countdown read nothing either.
      expect(c.read(tripTodayProvider), isNull);
      expect(c.read(tripPlanningProvider), isNull);
      expect(c.read(upcomingTripsProvider), isEmpty);

      expect(trips.reads, 0);
      expect(trips.windowRequests, isEmpty);
      expect(trips.discoverRequests, isEmpty);
    });

    test('on, the same family reads its trips and sees the card', () async {
      final trips = _CountingTrips();
      final c = await _container(trips: trips);

      expect(c.read(tripsOnProvider), isTrue);
      expect(await c.read(tripsProvider.future), hasLength(1));
      await c.read(allTripEntriesProvider.future);
      await c.read(allTripChecksProvider.future);
      expect(c.read(tripTodayProvider)?.trip.id, 't1');
      expect(trips.reads, greaterThan(0));
    });

    test('another module off leaves the trips on', () async {
      final c = await _container(trips: _CountingTrips(), off: {'shopping'});
      expect(c.read(tripsOnProvider), isTrue);
      expect(await c.read(tripsProvider.future), hasLength(1));
    });
  });

  group('services switched off', () {
    test('the trip pages ask no service and show none', () async {
      final services = _services();
      final c = await _container(
        trips: _CountingTrips(),
        services: services,
        off: {'services'},
      );
      await c.read(serviceSetupProvider.future);

      expect(c.read(tripServicesOnProvider), isFalse);
      for (final capability in ServiceCapability.values) {
        expect(
          c.read(tripServiceOffersProvider(capability)),
          isFalse,
          reason: '$capability',
        );
      }
      expect(await c.read(tripForecastProvider('t1').future), isNull);
      expect(await c.read(tripClimateProvider('t1').future), isNull);
      expect(await c.read(tripRouteProvider('t1').future), isNull);
      expect(await c.read(tripMapProvider('t1').future), isNull);
      expect(services.forecasts, isEmpty);
      expect(services.climates, isEmpty);

      // The trips themselves stay.
      expect(await c.read(tripsProvider.future), hasLength(1));
    });

    test('on, the same provider answers the trip page', () async {
      final services = _services();
      final c = await _container(trips: _CountingTrips(), services: services);
      await c.read(serviceSetupProvider.future);

      expect(
        c.read(tripServiceOffersProvider(ServiceCapability.forecast)),
        isTrue,
      );
      expect(await c.read(tripForecastProvider('t1').future), isNotNull);
      expect(services.forecasts, hasLength(1));
    });
  });
}
