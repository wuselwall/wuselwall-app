import 'package:flutter/material.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/home/application/home_slots.dart';
import 'package:wuselwall/features/home/application/home_tab.dart';
import 'package:wuselwall/features/tasks/contributions/board.dart';
import 'package:wuselwall/features/tasks/contributions/kid.dart';
import 'package:wuselwall/features/tasks/contributions/reminders.dart';
import 'package:wuselwall/features/tasks/contributions/search.dart';
import 'package:wuselwall/features/tasks/contributions/today.dart';
import 'package:wuselwall/features/tasks/ui/tasks_section.dart';

/// The manifest of this module (ADR-024): what the rest of the app knows about it. What
/// it adds to a shell goes into [FamilyModule.contributions], through the shell's slots.
final tasksModule = FamilyModule(
  id: 'tasks',
  name: (l10n) => l10n.tasksTitle,
  description: (l10n) => l10n.moduleTasksHelp,
  icon: Icons.task_alt,
  contributions: [
    homeSectionSlot.add((tab: HomeTab.tasks, section: tasksSection), order: 30),
    ...tasksBoardContributions,
    ...tasksKidContributions,
    ...tasksRemindersContributions,
    ...tasksSearchContributions,
    ...tasksTodayContributions,
  ],
);
