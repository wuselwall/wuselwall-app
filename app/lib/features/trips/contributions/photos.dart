import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/photos/photos.dart';
import 'package:wuselwall/features/trips/application/trip_providers.dart';
import 'package:wuselwall/features/trips/domain/trip_dates.dart';
import 'package:wuselwall/features/trips/domain/trip_models.dart';

/// What the trips add to the photos' slots (ADR-024, specs/32 "Trip pictures"): a trip
/// that is running or just ended is one of today's sets, so its pictures are on the
/// memories card, the kid homes and the wall's slideshow.
final List<Contribution<Object?>> tripsPhotosContributions = [
  photoSetsSlot.add(_recentTrips),
];

// A typed function, not a closure: a closure that reads a provider here would make the
// list of modules infer its own type through itself.
Future<List<PhotoSetRequest>> _recentTrips(
  Ref ref,
  DateTime today,
  int weeks,
) async => tripPhotoSets(
  await ref.watch(tripsProvider.future),
  today: today,
  weeks: weeks,
);

/// The trips whose pictures belong to [today]: planned or fixed, with dates, begun, and
/// not over for longer than [weeks] weeks; the one that ended last comes first. Only the
/// dates reach the photo library, never the title (ADR-025).
List<PhotoSetRequest> tripPhotoSets(
  List<Trip> trips, {
  required DateTime today,
  required int weeks,
}) {
  final recent = [
    for (final trip in trips)
      if (trip.hasDates &&
          trip.stage != TripStage.idea &&
          daysBetween(trip.startsOn!, today) >= 0 &&
          daysBetween(trip.endsOn!, today) <= weeks * 7)
        trip,
  ]..sort((a, b) => b.endsOn!.compareTo(a.endsOn!));
  return [
    for (final trip in recent)
      PhotoSetRequest(
        id: 'trip-${trip.id}',
        title: trip.title,
        from: trip.startsOn!,
        to: trip.endsOn!,
      ),
  ];
}
