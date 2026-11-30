import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/settings/application/settings_groups.dart';
import 'package:wuselwall/features/settings/application/settings_slots.dart';
import 'package:wuselwall/features/shopping/data/shopping_store.dart';
import 'package:wuselwall/features/shopping/ui/learned_words_section.dart';

/// What this module adds to the `settings` shell's slots (ADR-024): the learned words
/// under Einstellungen → Einkaufen, and emptying the outbox when the device leaves its
/// server (it belongs to that server's household).
final List<Contribution<Object?>> shoppingSettingsContributions = [
  settingsTileSlot.add(
    SettingsTileContribution(
      SettingsTile.learnedWords,
      (_) => const LearnedWordsSection(),
    ),
  ),
  serverLeaveSlot.add((ref) => ref.read(shoppingStoreProvider).clear()),
];
