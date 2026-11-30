import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/core/ui/emoji_picture.dart';
import 'package:wuselwall/core/ui/snackbars.dart';
import 'package:wuselwall/features/calendar/domain/event_icons.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/meals/application/meals_providers.dart';
import 'package:wuselwall/features/meals/application/meals_slots.dart';
import 'package:wuselwall/features/meals/data/meals_repository.dart';
import 'package:wuselwall/features/meals/ui/meals_format.dart';
import 'package:wuselwall/features/rituals/application/tradition_meal_providers.dart';
import 'package:wuselwall/features/rituals/ui/meal_wish_widgets.dart';

/// What the rituals add to the meal plan (ADR-024, specs/27): the children's wishes above
/// the week, a tradition's meal on its day, and whose wish a planned meal was.
final ritualsMealsContributions = <Contribution<Object?>>[
  mealsWeekHeaderSlot.add((weekStart) => MealWishTray(weekStart: weekStart)),
  mealsDaySlot.add((day) => _TraditionMeals(day: day)),
  mealsEntryMarkSlot.add(
    (entry) => switch (entry.wishedBy) {
      final wisher? => _WishedBy(profileId: wisher),
      null => const SizedBox.shrink(),
    },
  ),
];

/// A tradition's meal on its day, while that meal is still open: one chip each.
class _TraditionMeals extends ConsumerWidget {
  const _TraditionMeals({required this.day});

  final MealsPlanDay day;

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final suggestions = [
      for (final s in ref.watch(
        traditionMealSuggestionsProvider(day.weekStart),
      ))
        if (_sameDay(s.date, day.date) &&
            !day.entries.any((e) => e.slot == s.slot && e.hasDish))
          s,
    ];
    if (suggestions.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final s in suggestions)
          Padding(
            padding: const EdgeInsets.only(top: Tokens.space2),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: _TraditionMealChip(
                suggestion: s,
                warm: day.warm.contains(s.slot),
                onPressed: () => _plan(context, ref, s),
              ),
            ),
          ),
      ],
    );
  }

  /// Plans the tradition's meal in its slot: one tap, the usual meal_set.
  Future<void> _plan(
    BuildContext context,
    WidgetRef ref,
    TraditionMealSuggestion s,
  ) async {
    final result = await ref
        .read(mealsRepositoryProvider)
        .setMeal(
          actor: ref.read(actingProfileProvider),
          date: day.date,
          slot: s.slot,
          recipeId: s.recipeId,
          freeText: s.recipeId == null ? s.title : null,
        );
    if (!context.mounted) return;
    switch (result) {
      case Ok():
        ref.invalidate(mealEntriesProvider(day.weekStart));
      case Err(:final failure):
        context.showFailure(failure);
    }
  }
}

/// The one-tap suggestion of a tradition's meal ("🍕 Pizza") on its day; outside the
/// warm meal it names its slot too.
class _TraditionMealChip extends StatelessWidget {
  const _TraditionMealChip({
    required this.suggestion,
    required this.warm,
    required this.onPressed,
  });

  final TraditionMealSuggestion suggestion;
  final bool warm;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final s = suggestion;
    final icon = eventIconAsset(s.iconKey);
    return Tooltip(
      message: context.l10n.mealsTraditionSuggestion(s.title, s.tradition),
      child: ActionChip(
        avatar: icon == null
            ? const Icon(Icons.add, size: 18)
            : EmojiPicture(icon, size: 18),
        label: Text(
          warm ? s.title : '${s.title} · ${context.planSlotLabel(s.slot)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        onPressed: onPressed,
      ),
    );
  }
}

/// "Wunsch von Olivia" above a meal that was a child's wish (specs/27).
class _WishedBy extends ConsumerWidget {
  const _WishedBy({required this.profileId});

  final String profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final member = ref
        .watch(membersProvider)
        .value
        ?.where((m) => m.id == profileId)
        .firstOrNull;
    if (member == null) return const SizedBox.shrink();
    final ink = context.ww.member(member.color).ink;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_rounded, size: 16, color: ink),
        const SizedBox(width: 2),
        Flexible(
          child: Text(
            context.l10n.mealsWishedBy(member.displayName),
            style: Theme.of(context).textTheme.labelSmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
