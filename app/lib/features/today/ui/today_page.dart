import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/async_value_view.dart';
import 'package:wuselwall/core/ui/emoji_picture.dart';
import 'package:wuselwall/core/ui/empty_view.dart';
import 'package:wuselwall/core/ui/motion.dart';
import 'package:wuselwall/core/wusel/wusel.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/calendar/domain/event_icons.dart';
import 'package:wuselwall/features/home/application/home_tab.dart';
import 'package:wuselwall/features/kid/application/child_view.dart';
import 'package:wuselwall/features/meals/domain/meal_models.dart';
import 'package:wuselwall/features/rituals/application/ritual_providers.dart';
import 'package:wuselwall/features/rituals/ui/ritual_cards.dart';
import 'package:wuselwall/features/tasks/application/task_actions.dart';
import 'package:wuselwall/features/tasks/domain/tasks_models.dart';
import 'package:wuselwall/features/tasks/ui/task_widgets.dart';
import 'package:wuselwall/features/today/application/today_providers.dart';
import 'package:wuselwall/features/today/ui/approvals_card.dart';
import 'package:wuselwall/features/today/ui/getting_started_card.dart';
import 'package:wuselwall/features/today/ui/notice_cards.dart';
import 'package:wuselwall/features/trips/ui/trip_today_card.dart';
import 'package:wuselwall/features/wusel/application/ambience.dart';
import 'package:wuselwall/features/wusel/ui/family_wusel.dart';

/// Whether Today greets the first day of the Ferien with Wusel (specs/25 "Where Wusel
/// appears", a special day): only while the household keeps the Ferien occasion on,
/// and only when no other Wusel has the screen, since there is one per screen. The
/// birthday's party hat and the getting-started cheer come first.
final ferienWuselTodayProvider = Provider.autoDispose<bool>((ref) {
  final (edge, birthday) = ref.watch(
    ambienceProvider.select((a) => (a.ferien, a.birthdays.isNotEmpty)),
  );
  if (edge != FerienEdge.first || birthday) return false;
  return !ref.watch(setupCheerShowingProvider);
});

/// The adult home's first tab (specs/09 "Screens by register"): the setup card, then
/// what today holds for the acting profile. Each block hides when it is empty; when
/// nothing is left, one line in the middle of the rest says so and offers an event.
class TodayPage extends ConsumerWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final agenda = ref.watch(todayAgendaProvider);
    // Nothing about the list where it is switched off for whoever is here.
    final shoppingOpen = ref.watch(shoppingOfferedProvider)
        ? ref.watch(defaultShoppingOpenProvider)
        : 0;
    final empty = (agenda.value?.isEmpty ?? false) && shoppingOpen == 0;
    final ferienWusel = ref.watch(ferienWuselTodayProvider);
    return RefreshIndicator(
      onRefresh: () => refreshToday(ProviderScope.containerOf(context)),
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              Tokens.space4,
              Tokens.space2,
              Tokens.space4,
              empty ? 0 : Tokens.space6,
            ),
            sliver: SliverList.list(
              children: [
                const NoticeCards(),
                const ApprovalsCard(),
                const GettingStartedCard(),
                if (ferienWusel) const _FerienWusel(),
                const TripTodayCard(),
                const RitualCards(),
                if (!empty)
                  AsyncValueView<TodayAgenda>(
                    value: agenda,
                    onRetry: () => ref.invalidate(todayAgendaProvider),
                    data: (a) => _Agenda(agenda: a, shoppingOpen: shoppingOpen),
                  ),
              ],
            ),
          ),
          if (empty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyView(
                message: l10n.todayEmpty,
                scrolls: false,
                // The Ferien's Wusel is the screen's one.
                illustrated: !ferienWusel,
                actions: [
                  FilledButton.icon(
                    onPressed: () => context.push(Routes.eventNew),
                    icon: const Icon(Icons.add),
                    label: Text(l10n.calendarNewEvent),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The first day of the Ferien: Wusel waves, even for a grown-up who keeps it quiet,
/// because this is a special day. The line rotates by the date, so it is not the same
/// every holiday, and stays the first one in still mode.
class _FerienWusel extends ConsumerWidget {
  const _FerienWusel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = ref.watch(ritualTodayProvider);
    final lines = [
      l10n.wuselFerienFirst1,
      l10n.wuselFerienFirst2,
      l10n.wuselFerienFirst3,
    ];
    final dayOfYear = DateTime.utc(
      today.year,
      today.month,
      today.day,
    ).difference(DateTime.utc(today.year)).inDays;
    return Card(
      key: const ValueKey('today-ferien-wusel'),
      margin: const EdgeInsets.only(bottom: Tokens.space3),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Tokens.space4,
          vertical: Tokens.space3,
        ),
        child: WuselSays(
          line: lines[StillMode.enabled ? 0 : dayOfYear % lines.length],
          pose: WuselPose.wave,
          size: 72,
          quietAllowed: true,
        ),
      ),
    );
  }
}

class _Agenda extends ConsumerWidget {
  const _Agenda({required this.agenda, required this.shoppingOpen});

  final TodayAgenda agenda;
  final int shoppingOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (agenda.events.isNotEmpty) ...[
          _Header(title: l10n.todayAgendaTitle),
          _Block(
            children: [for (final e in agenda.events) _EventRow(event: e)],
          ),
        ],
        if (agenda.tasks.isNotEmpty) ...[
          _Header(title: l10n.todayTasksTitle),
          _Block(children: [for (final t in agenda.tasks) _TaskRow(task: t)]),
        ],
        if (agenda.warmMeals.isNotEmpty) ...[
          _Header(title: l10n.todayMealTitle),
          _Block(
            children: [
              for (final (:slot, :entry) in agenda.warmMeals)
                ListTile(
                  leading: const Icon(Icons.restaurant_outlined),
                  title: Text(
                    l10n.todayMealLine(
                      slot == PlanSlot.dinner
                          ? l10n.mealsSlotDinner
                          : l10n.mealsSlotLunch,
                      entry.title ?? '',
                    ),
                  ),
                ),
            ],
          ),
        ],
        if (shoppingOpen > 0) ...[
          _Header(title: l10n.todayShoppingTitle),
          _Block(
            children: [
              ListTile(
                leading: const Icon(Icons.shopping_cart_outlined),
                title: Text(l10n.todayShoppingOpen(shoppingOpen)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    ref.read(homeTabProvider.notifier).select(HomeTab.shopping),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Tokens.space4, bottom: Tokens.space2),
    child: Semantics(
      header: true,
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
  );
}

class _Block extends StatelessWidget {
  const _Block({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.symmetric(vertical: Tokens.space1),
    child: Column(children: children),
  );
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event});

  final Occurrence event;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final start = event.localStarts;
    final when = start == null
        ? l10n.todayAllDay
        : MaterialLocalizations.of(context)
              .formatTimeOfDay(start, alwaysUse24HourFormat: true);
    final asset = eventIconAsset(event.iconKey);
    return ListTile(
      // The event's picture, as a task row shows its own; a neutral calendar mark
      // keeps the titles in line when it has none. The title says what it is.
      leading: ExcludeSemantics(
        child: SizedBox.square(
          dimension: 28 * 1.4,
          child: Center(
            child: asset == null
                ? Icon(
                    Icons.event_outlined,
                    size: 28,
                    color: theme.colorScheme.onSurfaceVariant,
                  )
                : EmojiPicture(asset, size: 28),
          ),
        ),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            when,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          Text(event.title),
        ],
      ),
      subtitle: event.location == null ? null : Text(event.location!),
    );
  }
}

class _TaskRow extends ConsumerWidget {
  const _TaskRow({required this.task});

  final TaskInstance task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    // Ticked here, the row shows it at once and goes when the agenda refetches; no
    // sound or haptic on a grown-up's screen (specs/26 "Sound and haptics").
    final ticked = isTickShown(ref.watch(pendingTicksProvider), task);
    // A chore that needs a check waits for it once ticked: no strike-through, an
    // hourglass and the words, as on the Aufgaben tab (specs/06 "Verification").
    final waiting = awaitsCheckShown(ticked, task);
    final coin = task.points > 0
        ? PointsCoin(points: task.points, fontSize: 14, withUnit: true)
        : null;
    return ListTile(
      leading: TaskGlyph(iconKey: task.iconKey),
      title: TickedTitle(title: task.title, ticked: ticked && !waiting),
      subtitle: waiting
          ? Wrap(
              spacing: Tokens.space2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [?coin, Text(l10n.tasksWaitingApproval)],
            )
          : coin,
      trailing: TaskTickButton(
        ticked: ticked,
        waiting: waiting,
        onTick: () => unawaited(
          tickTask(context, ProviderScope.containerOf(context), task),
        ),
      ),
    );
  }
}
