import 'package:flutter/material.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/pocket_money/contributions/kid.dart';
import 'package:wuselwall/features/pocket_money/contributions/reminders.dart';
import 'package:wuselwall/features/pocket_money/contributions/settings.dart';
import 'package:wuselwall/features/pocket_money/contributions/today.dart';
import 'package:wuselwall/features/pocket_money/data/pocket_money_repository.dart';
import 'package:wuselwall/features/pocket_money/pocket_money_routes.dart';

/// The manifest of this module (ADR-024, specs/31): what the rest of the app knows about
/// it. What it adds to a shell goes into [FamilyModule.contributions], through the
/// shell's slots. It needs no other module and uses none: pocket money never touches
/// Ämtli, and no adult tab is its own (its page opens from Heute and Einstellungen).
final pocketMoneyModule = FamilyModule(
  id: pocketMoneyModuleId,
  name: (l10n) => l10n.modulePocketMoneyName,
  description: (l10n) => l10n.modulePocketMoneyHelp,
  icon: Icons.savings_outlined,
  routes: pocketMoneyRoutes,
  // Off by default and unknown to a server older than specs/31: without its switch it
  // is off, so an older server gets no page, row or tile of it.
  onWithoutSwitch: false,
  contributions: [
    ...pocketMoneyKidContributions,
    ...pocketMoneyRemindersContributions,
    ...pocketMoneySettingsContributions,
    ...pocketMoneyTodayContributions,
  ],
);
