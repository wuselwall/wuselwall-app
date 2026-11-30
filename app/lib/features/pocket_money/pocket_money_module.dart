import 'package:flutter/material.dart';
import 'package:wuselwall/core/modules/family_module.dart';

/// The manifest of this module (ADR-024, specs/31): what the rest of the app knows about
/// it. The server part is built; its screens come later, so it adds nothing to a shell
/// yet. It needs no other module and uses none: pocket money never touches Ämtli.
final pocketMoneyModule = FamilyModule(
  id: 'pocket_money',
  name: (l10n) => l10n.modulePocketMoneyName,
  description: (l10n) => l10n.modulePocketMoneyHelp,
  icon: Icons.savings_outlined,
);
