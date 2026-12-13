import 'package:flutter/material.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/trips/contributions/calendar.dart';
import 'package:wuselwall/features/trips/contributions/photos.dart';
import 'package:wuselwall/features/trips/contributions/settings.dart';
import 'package:wuselwall/features/trips/contributions/today.dart';
import 'package:wuselwall/features/trips/trips_routes.dart';
import 'package:wuselwall/features/trips/ui/services_contributions.dart';

/// The manifest of this module (ADR-024): what the rest of the app knows about it. What
/// it adds to a shell goes into [FamilyModule.contributions], through the shell's slots.
final tripsModule = FamilyModule(
  id: 'trips',
  name: (l10n) => l10n.tripsTitle,
  description: (l10n) => l10n.moduleTripsHelp,
  icon: Icons.luggage_outlined,
  uses: const {'photos', 'services', 'shopping'},
  routes: tripsRoutes,
  contributions: [
    ...tripsServicesContributions,
    ...tripsPhotosContributions,
    ...tripsCalendarContributions,
    ...tripsSettingsContributions,
    ...tripsTodayContributions,
  ],
);
