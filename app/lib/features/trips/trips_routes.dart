import 'package:flutter/material.dart' show DateTimeRange;
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/features/trips/domain/trip_entry_args.dart';
import 'package:wuselwall/features/trips/domain/trip_models.dart';
import 'package:wuselwall/features/trips/ui/trip_compare_page.dart';
import 'package:wuselwall/features/trips/ui/trip_discover_page.dart';
import 'package:wuselwall/features/trips/ui/trip_entry_page.dart';
import 'package:wuselwall/features/trips/ui/trip_page.dart';
import 'package:wuselwall/features/trips/ui/trip_windows_page.dart';
import 'package:wuselwall/features/trips/ui/trips_page.dart';

/// The pages of the trips (ADR-024, specs/30): the router has them only while the module
/// is on. Static paths first: `/trips/discover` is not a trip called "discover".
final List<RouteBase> tripsRoutes = [
  materialRoute(path: Routes.trips, builder: (_, _) => const TripsPage()),
  materialRoute(
    path: Routes.tripDiscover,
    builder: (_, state) =>
        TripDiscoverPage(range: state.extra as DateTimeRange?),
  ),
  materialRoute(
    path: Routes.tripWindows,
    builder: (_, state) =>
        TripWindowsPage(tripId: state.uri.queryParameters['trip']),
  ),
  materialRoute(
    path: Routes.tripPathTemplate,
    builder: (_, state) => TripPage(tripId: state.pathParameters['id']!),
  ),
  materialRoute(
    path: Routes.tripComparePathTemplate,
    builder: (_, state) => TripComparePage(
      tripId: state.pathParameters['id']!,
      kind: switch (state.uri.queryParameters['kind']) {
        'transport' => EntryKind.transport,
        'stay' => EntryKind.stay,
        'rental' => EntryKind.rental,
        _ => null,
      },
    ),
  ),
  materialRoute(
    path: Routes.tripEntryPathTemplate,
    builder: (_, state) => TripEntryPage(
      tripId: state.pathParameters['id']!,
      args: state.extra is TripEntryArgs ? state.extra! as TripEntryArgs : null,
    ),
  ),
];
