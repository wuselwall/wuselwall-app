import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/today/application/today_slots.dart';
import 'package:wuselwall/features/trips/ui/trip_today_card.dart';

/// What this module adds to the adult Today tab (ADR-024): the next trip's countdown, or
/// the trip being planned, before the rituals' cards.
final List<Contribution<Object?>> tripsTodayContributions = [
  todayCardSlot.add(const TripTodayCard(), order: 10),
];
