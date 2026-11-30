import 'package:flutter/material.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/home/application/home_slots.dart';
import 'package:wuselwall/features/home/application/home_tab.dart';
import 'package:wuselwall/features/meals/contributions/board.dart';
import 'package:wuselwall/features/meals/contributions/search.dart';
import 'package:wuselwall/features/meals/contributions/today.dart';
import 'package:wuselwall/features/meals/meals_routes.dart';
import 'package:wuselwall/features/meals/ui/meals_section.dart';

/// The manifest of this module (ADR-024): what the rest of the app knows about it. What
/// it adds to a shell goes into [FamilyModule.contributions], through the shell's slots.
final mealsModule = FamilyModule(
  id: 'meals',
  name: (l10n) => l10n.mealsTitle,
  description: (l10n) => l10n.moduleMealsHelp,
  icon: Icons.restaurant_menu,
  uses: const {'shopping'},
  routes: mealsRoutes,
  contributions: [
    homeSectionSlot.add((tab: HomeTab.meals, section: mealsSection), order: 40),
    ...mealsBoardContributions,
    ...mealsSearchContributions,
    ...mealsTodayContributions,
  ],
);
