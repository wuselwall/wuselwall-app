import 'package:flutter/material.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/home/application/home_slots.dart';
import 'package:wuselwall/features/home/application/home_tab.dart';
import 'package:wuselwall/features/school/contributions/board.dart';
import 'package:wuselwall/features/school/contributions/calendar.dart';
import 'package:wuselwall/features/school/contributions/holidays.dart';
import 'package:wuselwall/features/school/contributions/kid.dart';
import 'package:wuselwall/features/school/contributions/reminders.dart';
import 'package:wuselwall/features/school/contributions/today.dart';
import 'package:wuselwall/features/school/contributions/wusel.dart';
import 'package:wuselwall/features/school/school_routes.dart';
import 'package:wuselwall/features/school/ui/schedule_section.dart';

/// The manifest of this module (ADR-024): what the rest of the app knows about it. What
/// it adds to a shell goes into [FamilyModule.contributions], through the shell's slots.
final schoolModule = FamilyModule(
  id: 'school',
  name: (l10n) => l10n.scheduleTitle,
  description: (l10n) => l10n.moduleSchoolHelp,
  icon: Icons.school_outlined,
  routes: schoolRoutes,
  contributions: [
    homeSectionSlot.add((
      tab: HomeTab.schedule,
      section: scheduleSection,
    ), order: 20),
    ...schoolBoardContributions,
    ...schoolCalendarContributions,
    ...schoolHolidaysContributions,
    ...schoolKidContributions,
    ...schoolRemindersContributions,
    ...schoolTodayContributions,
    ...schoolWuselContributions,
  ],
);
