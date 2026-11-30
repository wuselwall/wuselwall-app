import 'package:flutter/material.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/home/application/home_slots.dart';
import 'package:wuselwall/features/home/application/home_tab.dart';
import 'package:wuselwall/features/shopping/contributions/board.dart';
import 'package:wuselwall/features/shopping/contributions/kid.dart';
import 'package:wuselwall/features/shopping/contributions/search.dart';
import 'package:wuselwall/features/shopping/contributions/settings.dart';
import 'package:wuselwall/features/shopping/contributions/today.dart';
import 'package:wuselwall/features/shopping/shopping_routes.dart';
import 'package:wuselwall/features/shopping/ui/shopping_section.dart';

/// The id the server knows Einkaufen by: the setting `module.shopping` switches it.
const shoppingModuleId = 'shopping';

/// The manifest of this module (ADR-024): what the rest of the app knows about it. What
/// it adds to a shell goes into [FamilyModule.contributions], through the shell's slots.
final shoppingModule = FamilyModule(
  id: shoppingModuleId,
  name: (l10n) => l10n.shoppingTitle,
  description: (l10n) => l10n.moduleShoppingHelp,
  icon: Icons.shopping_basket,
  routes: shoppingRoutes,
  contributions: [
    homeSectionSlot.add((
      tab: HomeTab.shopping,
      section: shoppingSection,
    ), order: 50),
    ...shoppingBoardContributions,
    ...shoppingKidContributions,
    ...shoppingSearchContributions,
    ...shoppingSettingsContributions,
    ...shoppingTodayContributions,
  ],
);
