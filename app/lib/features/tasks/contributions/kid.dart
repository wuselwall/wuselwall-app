import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/core/ui/swipe_stepper.dart';
import 'package:wuselwall/features/kid/application/kid_providers.dart';
import 'package:wuselwall/features/kid/application/kid_slots.dart';
import 'package:wuselwall/features/tasks/application/kid_tasks.dart';
import 'package:wuselwall/features/tasks/application/tasks_providers.dart';
import 'package:wuselwall/features/tasks/ui/kid_chores.dart';
import 'package:wuselwall/features/tasks/ui/kid_new_badge.dart';
import 'package:wuselwall/features/tasks/ui/kid_points_page.dart';
import 'package:wuselwall/features/wusel/application/wusel_settings.dart';

/// What this module adds to the `kid` shell's slots (ADR-024): the points tab and page,
/// the balance beside the greeting, the chores of a child's day, a new badge, and what
/// keeps Wusel waiting.
final List<Contribution<Object?>> tasksKidContributions = [
  kidTabSlot.add((
    tab: KidTab.points,
    offered: null,
    build: (actor) =>
        KidPointsPage(key: ValueKey('points-$actor'), actor: actor!),
  )),
  // Back from the points is a swipe back to the day page (specs/09 "Gestures").
  kidSimplePageSlot.add((
    tab: KidTab.points,
    offered: null,
    build: (open) => SwipeStepper(
      key: const ValueKey('kid-simple-points-swipe'),
      onPrevious: open.onBack,
      child: KidPointsPage(
        key: ValueKey('points-${open.member.id}'),
        actor: open.member.id,
      ),
    ),
  )),
  kidBalanceSlot.add((day) => KidPointsBalance(day: day)),
  // A grown-up's yes to a wished reward, from another device: the badge sound.
  kidListenSlot.add(kidListenForApprovals),
  // A new badge is Wusel's line in the greeting, which holds up the star; only without
  // a lively Wusel does it take a slim line of its own.
  kidUnderGreetingSlot.add(
    (context, ref, day) => [
      if (ref.watch(lighterDayProvider).wusel != WuselPresence.lively)
        KidNewBadge(actor: day.actor, withWusel: false),
    ],
    order: 10,
  ),
  kidTodaySectionsSlot.add(kidChores, order: 10),
  kidSimpleLeadSlot.add(
    (context, ref, day) => [if (day.isToday) ...kidChores(context, ref, day)],
  ),
  kidGreetingNewsSlot.add(
    (context, ref, actor) => KidGreetingNews(
      // The day's chores still loading: after a while Wusel thinks.
      loading: () => ref.watch(
        tasksTodayProvider.select((t) => t.isLoading && !t.hasValue),
      ),
      badge: () {
        final badge = ref.watch(kidNewBadgeProvider(actor));
        if (badge == null) return null;
        return (
          id: badge.id,
          title: badge.title,
          announce: () => KidNewBadge.cueOnce(context, ref, actor, badge),
        );
      },
    ),
  ),
];
