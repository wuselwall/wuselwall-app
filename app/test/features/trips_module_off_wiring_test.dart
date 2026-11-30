import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/calendar/ui/event_editor_page.dart';
import 'package:wuselwall/features/services/domain/service_models.dart';
import 'package:wuselwall/features/trips/domain/trip_functions.dart';
import 'package:wuselwall/features/trips/domain/trip_models.dart';
import 'package:wuselwall/features/trips/ui/trip_page.dart';
import 'package:wuselwall/l10n/generated/app_localizations_de.dart';

import '../support/fake_trips.dart';
import '../support/fakes.dart';

// What the calendar shows of the trips while the family has switched them off (ADR-024,
// issue #350, specs/30 "Switching the module off"): a trip's appointment stays, read-only,
// and nothing offers a trip. Test data only.

final _de = AppLocalizationsDe();

/// Today, because the calendar opens on the day of the device's own clock.
final _today = DateUtils.dateOnly(DateTime.now());
final _now = DateTime(_today.year, _today.month, _today.day, 9, 30);

final _trip = Trip(
  id: 't1',
  title: 'Sardinien',
  stage: TripStage.fixed,
  startsOn: DateTime(_today.year, _today.month, _today.day + 10),
  endsOn: DateTime(_today.year, _today.month, _today.day + 17),
);

Uint8List _file(List<List<String>> events) => Uint8List.fromList(
  utf8.encode(
    [
      'BEGIN:VCALENDAR',
      'VERSION:2.0',
      for (final lines in events) ...['BEGIN:VEVENT', ...lines, 'END:VEVENT'],
      'END:VCALENDAR',
      '',
    ].join('\r\n'),
  ),
);

final _year = _today.year + 1;
final _flight = [
  'UID:flight@example.org',
  'SUMMARY:Flug Zürich - Olbia',
  'DTSTART;TZID=Europe/Zurich:${_year}0127T104000',
  'DTEND;TZID=Europe/Zurich:${_year}0127T123000',
];
final _hotel = [
  'UID:hotel@example.org',
  'SUMMARY:Hotel Mare',
  'DTSTART;VALUE=DATE:${_year}0127',
  'DTEND;VALUE=DATE:${_year}0206',
];

Future<ProviderContainer> _pump(
  WidgetTester t, {
  required bool tripsOn,
  List<Occurrence> items = const [],
  Map<String, CalendarEvent> events = const {},
  Size size = const Size(1000, 1200),
}) async {
  final container = await pumpApp(
    t,
    overrides: [
      ...baseOverrides(
        identity: FakeIdentityRepository(current: device()),
        trips: FakeTripsRepository(trips: [_trip]),
        now: _now,
      ),
      moduleSwitchesProvider.overrideWithValue({'trips': tripsOn}),
    ],
    calendar: FakeCalendarRepository(items, events),
    size: size,
  );
  await openTab(t, 'Kalender');
  return container;
}

Future<void> _import(
  WidgetTester t,
  Uint8List bytes, {
  required bool tripsOn,
}) async {
  final container = await _pump(
    t,
    tripsOn: tripsOn,
    size: const Size(390, 1000),
  );
  unawaited(
    container.read(routerProvider).push(Routes.eventImport, extra: bytes),
  );
  await t.pumpAndSettle();
}

final _toTrip = find.byKey(const ValueKey('import-event-to-trip'));

/// The discover page with a weather service set up, and the module services [servicesOn].
Future<FakeTripsRepository> _discover(
  WidgetTester t, {
  required bool servicesOn,
}) async {
  final trips = FakeTripsRepository(
    discovered: const DiscoverResult(
      places: [
        DiscoverPlace(
          key: 'davos',
          name: 'Davos',
          country: 'CH',
          lat: 46.8,
          lon: 9.84,
          tags: ['mountains'],
        ),
      ],
    ),
  );
  final container = await pumpApp(
    t,
    size: const Size(390, 1200),
    overrides: [
      ...baseOverrides(
        identity: FakeIdentityRepository(current: device()),
        trips: trips,
        services: FakeServicesRepository(
          catalogueList: [
            ServiceProviderInfo.fromJson(const {
              'id': 'open-meteo',
              'name': 'Open-Meteo',
              'homepage': 'https://open-meteo.com',
              'needs_key': false,
              'cost': 'free',
              'capabilities': ['climate', 'geocode'],
              'receives': ['coordinates'],
            }),
          ],
          states: const [
            ServiceProviderState(
              provider: 'open-meteo',
              enabled: true,
              capabilities: [ServiceCapability.climate],
            ),
          ],
        ),
      ),
      moduleSwitchesProvider.overrideWithValue({'services': servicesOn}),
    ],
  );
  container
      .read(routerProvider)
      .go(
        Routes.tripDiscover,
        extra: DateTimeRange(
          start: DateTime(_year, 7, 3),
          end: DateTime(_year, 7, 11),
        ),
      );
  await t.pumpAndSettle();
  await t.tap(find.text(_de.tripDiscoverWishes));
  await t.pumpAndSettle();
  return trips;
}

/// The climate wish "Wenig Regen".
FilterChip _dry(WidgetTester t) =>
    t.widget<FilterChip>(find.widgetWithText(FilterChip, _de.tripDiscoverDry));

void main() {
  group('a trip\'s appointment with the trips off', () {
    final occurrence = Occurrence(
      id: 'Sardinien|${_today.toIso8601String().substring(0, 10)}',
      eventId: 'e-Sardinien',
      calendarId: 'cal',
      title: 'Sardinien',
      kind: EventKind.appointment,
      status: EventStatus.confirmed,
      importance: Importance.normal,
      allDay: true,
      start: _today,
      end: DateTime(_today.year, _today.month, _today.day + 1),
      localStartDate: _today,
      localEndDate: _today,
      tripId: 't1',
    );
    final event = CalendarEvent(
      id: 'e-Sardinien',
      title: 'Sardinien',
      kind: EventKind.appointment,
      isAllDay: true,
      startDate: _today,
      endDate: _today,
      tripId: 't1',
    );

    testWidgets('stays in the calendar and opens read-only', (t) async {
      await _pump(
        t,
        tripsOn: false,
        items: [occurrence],
        events: {'e-Sardinien': event},
      );
      expect(find.byKey(const ValueKey('calendar-trips')), findsNothing);
      await t.tap(find.text('Sardinien').first);
      await t.pumpAndSettle();
      expect(find.byType(TripPage), findsNothing);
      expect(find.byType(EventEditorPage), findsOneWidget);
      expect(find.byKey(const ValueKey('trip-event-notice')), findsOneWidget);
      expect(find.byKey(const ValueKey('trip-event-open')), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('opens the trip again once they are on', (t) async {
      await _pump(
        t,
        tripsOn: true,
        items: [occurrence],
        events: {'e-Sardinien': event},
      );
      expect(find.byKey(const ValueKey('calendar-trips')), findsOneWidget);
      await t.tap(find.text('Sardinien').first);
      await t.pumpAndSettle();
      expect(find.byType(TripPage), findsOneWidget);
    });
  });

  group('a calendar file with the trips off', () {
    testWidgets('with one event is imported, no trip offered', (t) async {
      await _import(t, _file([_flight]), tripsOn: false);
      expect(find.byKey(const ValueKey('import-event-save')), findsOneWidget);
      expect(_toTrip, findsNothing);
    });

    testWidgets('with several events is refused as without trips', (t) async {
      await _import(t, _file([_flight, _hotel]), tripsOn: false);
      expect(find.text(_de.eventImportSeveral), findsOneWidget);
      expect(find.text(_de.tripImportSeveral), findsNothing);
      expect(_toTrip, findsNothing);
    });

    testWidgets('offers the trip once they are on', (t) async {
      await _import(t, _file([_flight, _hotel]), tripsOn: true);
      expect(_toTrip, findsOneWidget);
    });
  });

  group('the discover page with the services off', () {
    testWidgets('names no service and points to none', (t) async {
      final trips = await _discover(t, servicesOn: false);
      expect(_dry(t).onSelected, isNull);
      expect(find.text(_de.tripDiscoverNeedsClimate), findsNothing);
      expect(find.text(_de.tripDiscoverNeedsHome), findsNothing);
      expect(find.text(_de.tripDiscoverOpenServices), findsNothing);
      // The home place is the trips' own: without one, the hint says where a parent
      // sets it (Einstellungen → Familie), with no way to the services.
      expect(find.text(_de.tripDiscoverNeedsHomeInFamily), findsOneWidget);
      expect(trips.discoverRequests, isNotEmpty);
      expect(t.takeException(), isNull);
    });

    testWidgets('offers the weather wishes once they are on', (t) async {
      await _discover(t, servicesOn: true);
      expect(_dry(t).onSelected, isNotNull);
      expect(find.text(_de.tripDiscoverNeedsHomeInFamily), findsNothing);
    });
  });
}
