import 'package:flutter/material.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/shortcuts/assistants_routes.dart';
import 'package:wuselwall/features/shortcuts/contributions/settings.dart';

/// The manifest of this module (ADR-024): what the rest of the app knows about it. What
/// it adds to a shell goes into [FamilyModule.contributions], through the shell's slots.
final assistantsModule = FamilyModule(
  id: 'assistants',
  name: (l10n) => l10n.moduleAssistantsName,
  description: (l10n) => l10n.moduleAssistantsHelp,
  icon: Icons.mic_none_outlined,
  routes: assistantsRoutes,
  contributions: [...assistantsSettingsContributions],
);
