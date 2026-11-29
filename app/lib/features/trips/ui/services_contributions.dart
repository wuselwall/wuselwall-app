import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/services/application/services_slots.dart';
import 'package:wuselwall/features/trips/ui/trip_home_editor.dart';

/// What the trips add to the page Wetter und Karten (ADR-024): the home place, where a
/// trip's distances are counted from (specs/30 "Discovery").
final tripsServicesContributions = <Contribution<Object?>>[
  servicesPageSectionSlot.add((canEdit) => TripHomeEditor(canEdit: canEdit)),
];
