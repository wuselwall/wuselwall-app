import 'package:flutter/material.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/services/contributions/settings.dart';
import 'package:wuselwall/features/services/services_routes.dart';

/// The manifest of this module (ADR-024): what the rest of the app knows about it. What
/// it adds to a shell goes into [FamilyModule.contributions], through the shell's slots.
final servicesModule = FamilyModule(
  id: 'services',
  name: (l10n) => l10n.moduleServicesName,
  description: (l10n) => l10n.moduleServicesHelp,
  icon: Icons.cloud_outlined,
  routes: servicesRoutes,
  contributions: [...servicesSettingsContributions],
);
