import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/rituals/ui/table_question_widgets.dart';
import 'package:wuselwall/features/settings/application/settings_groups.dart';
import 'package:wuselwall/features/settings/application/settings_slots.dart';

/// What this module adds to the `settings` shell's slots (ADR-024): the way to the
/// family's own table questions under Einstellungen → Rituale.
final List<Contribution<Object?>> ritualsSettingsContributions = [
  settingsTileSlot.add(
    SettingsTileContribution(
      SettingsTile.familyQuestions,
      (_) => const FamilyQuestionsTile(),
    ),
  ),
];
