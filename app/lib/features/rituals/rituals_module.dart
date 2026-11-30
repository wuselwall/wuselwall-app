import 'package:flutter/material.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/rituals/contributions/board.dart';
import 'package:wuselwall/features/rituals/contributions/calendar.dart';
import 'package:wuselwall/features/rituals/contributions/kid.dart';
import 'package:wuselwall/features/rituals/contributions/settings.dart';
import 'package:wuselwall/features/rituals/contributions/today.dart';
import 'package:wuselwall/features/rituals/contributions/wusel.dart';
import 'package:wuselwall/features/rituals/ui/meals_contributions.dart';

/// The manifest of this module (ADR-024): what the rest of the app knows about it. What
/// it adds to a shell goes into [FamilyModule.contributions], through the shell's slots.
final ritualsModule = FamilyModule(
  id: 'rituals',
  name: (l10n) => l10n.moduleRitualsName,
  description: (l10n) => l10n.moduleRitualsHelp,
  icon: Icons.forum_outlined,
  uses: const {'meals', 'school', 'tasks', 'trips'},
  contributions: [
    ...ritualsMealsContributions,
    ...ritualsBoardContributions,
    ...ritualsCalendarContributions,
    ...ritualsKidContributions,
    ...ritualsSettingsContributions,
    ...ritualsTodayContributions,
    ...ritualsWuselContributions,
  ],
);
