import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/kid/application/kid_providers.dart';
import 'package:wuselwall/features/kid/application/kid_slots.dart';
import 'package:wuselwall/features/rituals/application/ritual_providers.dart';
import 'package:wuselwall/features/rituals/application/today_tradition_provider.dart';
import 'package:wuselwall/features/rituals/ui/countdown_widgets.dart';
import 'package:wuselwall/features/rituals/ui/meal_wish_widgets.dart';
import 'package:wuselwall/features/rituals/ui/table_question_widgets.dart';
import 'package:wuselwall/features/rituals/ui/week_review_widgets.dart';

/// What this module adds to the `kid` shell's slots (ADR-024, specs/27): the family's
/// two moments under the greeting, what the child looks forward to, the child's meal
/// wish, and today's tradition and the nearest countdown in Wusel's greeting.
final List<Contribution<Object?>> ritualsKidContributions = [
  // The two moments of the family's rituals, each only at its time.
  kidUnderGreetingSlot.add(
    (context, ref, day) => [
      if (day.isToday) ...const [
        WeekReviewCard(kid: true),
        TableQuestionCard(kid: true),
      ],
    ],
    order: 20,
  ),
  // "Mein Tag": after the chores, before school.
  kidTodaySectionsSlot.add(
    (context, ref, day) => [KidCountdowns(actor: day.actor)],
    order: 20,
  ),
  kidAfterMealSlot.add(
    (context, ref, day) => [if (day.isToday) KidWishCard(member: day.member)],
  ),
  kidGreetingNewsSlot.add(
    (context, ref, actor) => KidGreetingNews(
      tradition: () => ref.watch(todayTraditionProvider),
      countdown: () {
        final countdown = ref
            .watch(countdownsProvider)
            .where((c) => c.isFor(actor))
            .firstOrNull;
        if (countdown == null) return null;
        final l10n = context.l10n;
        final today = ref.watch(kidTodayProvider);
        return (
          title: countdownTitle(l10n, countdown, viewer: actor, today: today),
          when: countdownWhen(l10n, countdown, today),
        );
      },
    ),
  ),
];
