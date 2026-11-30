import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/calendar/application/calendar_slots.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/calendar/domain/event_templates.dart';
import 'package:wuselwall/features/trips/application/trip_providers.dart';
import 'package:wuselwall/features/trips/ui/trip_calendar_parts.dart';

/// What this module adds to the `calendar` shell's slots (ADR-024, specs/30): the way to
/// Reisen above the calendar's buttons, a trip's appointment that opens its trip, "Reise
/// öffnen" in the editor, "Reise planen" beside the holiday tile of *Neuer Termin*, and a
/// calendar file that goes into a trip.
final List<Contribution<Object?>> tripsCalendarContributions = [
  calendarFabSlot.add(
    CalendarFabAction(
      id: 'trips',
      icon: Icons.luggage_outlined,
      tooltip: (l10n) => l10n.tripsTitle,
      offered: _offered,
      onPressed: (context) => unawaited(context.push(Routes.trips)),
    ),
  ),
  calendarOccurrenceOpenSlot.add(_openTrip),
  eventOwnerActionSlot.add((event) => OpenTripButton(event: event)),
  // Beside the holiday tile, which keeps working as before: planning the whole trip.
  newEventTileSlot.add(
    NewEventTile(
      key: const ValueKey('event-template-trip'),
      title: (l10n) => l10n.tripCalendarPlanTitle,
      line: (l10n) => l10n.tripCalendarPlanLine,
      icon: Icons.luggage_outlined,
      after: EventStarter.holiday,
      offered: _offered,
      onTap: (context, _) async {
        unawaited(context.push(Routes.trips));
        return false;
      },
    ),
  ),
  // A booking's file often holds several events: they can go into a trip.
  eventFileDestinationSlot.add(
    EventFileDestination(
      offered: _toTrip,
      takesSeveral: (l10n) => l10n.tripImportSeveral,
      button: (bytes, {required filled}) =>
          TripImportButton(bytes: bytes, filled: filled),
    ),
  ),
];

// Typed functions, not closures: a closure that reads a provider here would make the
// list of modules infer its own type through itself.

bool _offered(WidgetRef ref) => ref.watch(tripsOfferedProvider);

/// Upcoming trips this file's events can be added to.
bool _toTrip(WidgetRef ref) =>
    ref.watch(tripsOfferedProvider) &&
    ref.watch(upcomingTripsProvider).isNotEmpty;

/// A trip's appointment opens the trip, where trips are on offer.
bool _openTrip(BuildContext context, Occurrence occurrence) {
  final trip = occurrence.tripId;
  if (trip == null ||
      !ProviderScope.containerOf(context).read(tripsOfferedProvider)) {
    return false;
  }
  unawaited(context.push(Routes.tripPath(trip)));
  return true;
}
