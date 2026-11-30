import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/time/clock.dart';
import 'package:wuselwall/core/ui/async_value_view.dart';
import 'package:wuselwall/core/ui/emoji_picture.dart';
import 'package:wuselwall/core/ui/empty_view.dart';
import 'package:wuselwall/core/ui/motion.dart';
import 'package:wuselwall/core/wusel/wusel.dart';
import 'package:wuselwall/features/birthdays/ui/birthday_today_card.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/calendar/domain/event_icons.dart';
import 'package:wuselwall/features/today/application/today_providers.dart';
import 'package:wuselwall/features/today/application/today_slots.dart';
import 'package:wuselwall/features/today/ui/getting_started_card.dart';
import 'package:wuselwall/features/today/ui/notice_cards.dart';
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
/// The modules' cards and blocks come through the slots of `today_slots.dart`.
class TodayPage extends ConsumerWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final agenda = ref.watch(todayAgendaProvider);
    final summaries = ref.watch(todaySummaryProvider);
    final empty = (agenda.value?.isEmpty ?? false) && summaries.isEmpty;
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
                ...ref.slot(todayAlertSlot),
                const GettingStartedCard(),
                if (ferienWusel) const _FerienWusel(),
                ...ref.slot(todayCardSlot),
                const BirthdayTodayCard(),
                ...ref.slot(todayMomentSlot),
                if (!empty)
                  AsyncValueView<TodayAgenda>(
                    value: agenda,
                    onRetry: () => ref.invalidate(todayAgendaProvider),
                    data: (a) => _Agenda(agenda: a, summaries: summaries),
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
    final today = ref.watch(todayProvider);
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

class _Agenda extends StatelessWidget {
  const _Agenda({required this.agenda, required this.summaries});

  final TodayAgenda agenda;
  final List<TodayBlock> summaries;

  @override
  Widget build(BuildContext context) {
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
        for (final block in [...agenda.blocks, ...summaries]) ...[
          _Header(title: block.title(l10n)),
          _Block(children: block.rows),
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
