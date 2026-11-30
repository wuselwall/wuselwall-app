import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/time/clock.dart';
import 'package:wuselwall/features/meals/application/meals_providers.dart';
import 'package:wuselwall/features/meals/domain/meal_models.dart';
import 'package:wuselwall/features/settings/application/household_settings_providers.dart';
import 'package:wuselwall/features/settings/domain/household_setting.dart';
import 'package:wuselwall/features/today/application/today_slots.dart';

/// Today's warm meals with a dish planned, in the day's order (none, one, or lunch and
/// dinner), as a block of the adult Today agenda.
Future<TodayBlock?> mealsTodayBlock(
  Ref ref,
  DateTime today,
  String? actor,
) async {
  // Settings are not awaited: without them the defaults apply, and the server keeps
  // the household's real answer for the wall display.
  final settings =
      ref.watch(householdSettingsProvider).value ?? const <SettingEntry>[];
  final entries = await ref.watch(mealEntriesProvider(mondayOf(today)).future);
  final rows = [
    for (final slot in warmSlotsOf(today, settings))
      if (entryAt(entries, today, slot) case final entry? when entry.hasDish)
        TodayMealRow(slot: slot, dish: entry.title ?? ''),
  ];
  if (rows.isEmpty) return null;
  return TodayBlock(title: (l10n) => l10n.todayMealTitle, rows: rows);
}

/// What a pull on Today fetches again: this week's plan.
Future<void> refreshMealsToday(ProviderContainer container) async {
  container.invalidate(
    mealEntriesProvider(mondayOf(container.read(todayProvider))),
  );
}

/// One warm meal on the adult Today tab: "Abendessen: Pizza".
class TodayMealRow extends StatelessWidget {
  const TodayMealRow({required this.slot, required this.dish, super.key});

  final PlanSlot slot;
  final String dish;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListTile(
      leading: const Icon(Icons.restaurant_outlined),
      title: Text(
        l10n.todayMealLine(
          slot == PlanSlot.dinner ? l10n.mealsSlotDinner : l10n.mealsSlotLunch,
          dish,
        ),
      ),
    );
  }
}
