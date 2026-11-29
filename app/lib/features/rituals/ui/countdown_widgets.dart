import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/emoji_picture.dart';
import 'package:wuselwall/core/ui/whole_words_text.dart';
import 'package:wuselwall/features/board/ui/board_fit.dart';
import 'package:wuselwall/features/board/ui/board_grid.dart';
import 'package:wuselwall/features/calendar/domain/event_icons.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/kid/ui/kid_widgets.dart';
import 'package:wuselwall/features/rituals/application/ritual_providers.dart';
import 'package:wuselwall/features/rituals/domain/countdown.dart';
import 'package:wuselwall/features/trips/application/trip_providers.dart';

/// What a countdown is called on screen: a birthday says the age the member turns
/// ("Paul wird 8", specs/27), or just whose birthday it is when the age is unknown.
/// To [viewer] their own birthday is theirs ("Du wirst 8"), and on the day itself
/// ([today] given) "Du hast Geburtstag!", never their name as if it were someone else's.
String countdownTitle(
  AppLocalizations l10n,
  Countdown c, {
  String? viewer,
  DateTime? today,
}) {
  final own =
      c.kind == CountdownKind.birthday &&
      viewer != null &&
      c.memberId == viewer;
  return switch (c.kind) {
    CountdownKind.birthday
        when own && today != null && c.daysFrom(today) <= 0 =>
      l10n.countdownBirthdayYouToday,
    CountdownKind.birthday when own && c.age != null =>
      l10n.countdownBirthdayYouTurn(c.age!),
    CountdownKind.birthday when own => l10n.countdownBirthdayYou,
    CountdownKind.birthday when c.age != null => l10n.countdownBirthdayTurns(
      c.title,
      c.age!,
    ),
    CountdownKind.birthday => l10n.countdownBirthdayOf(c.title),
    CountdownKind.homecoming => l10n.countdownHomecoming(c.title),
    CountdownKind.ferien || CountdownKind.event => c.title,
  };
}

/// How long until it happens. Children and the wall count nights up to a week
/// ("noch 3× schlafen"), then days; grown-ups read "in 3 Tagen" (specs/27).
String countdownWhen(
  AppLocalizations l10n,
  Countdown c,
  DateTime today, {
  bool sleeps = true,
}) {
  final days = c.daysFrom(today);
  if (days <= 0) return l10n.countdownToday;
  if (days == 1) return l10n.countdownTomorrow;
  if (!sleeps) return l10n.countdownInDays(days);
  return days <= 7 ? l10n.countdownSleeps(days) : l10n.countdownDaysLeft(days);
}

Widget _icon(Countdown c, double size) => EmojiPicture(
  eventIconAsset(c.iconKey) ?? eventIconAsset('star')!,
  size: size,
);

/// "Worauf ich mich freue": the child's own countdowns and the whole family's, as
/// big cards (specs/27 "Vorfreude").
class KidCountdowns extends ConsumerWidget {
  const KidCountdowns({required this.actor, super.key});

  final String actor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = ref.watch(ritualTodayProvider);
    final list = [
      for (final c in ref.watch(countdownsProvider))
        if (c.isFor(actor)) c,
    ].take(3).toList();
    if (list.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KidSectionTitle(l10n.kidLookingForward),
        for (final c in list)
          Padding(
            padding: const EdgeInsets.only(bottom: Tokens.space2),
            child: KidCard(
              // On a phone the "noch 3× schlafen" goes under the title, which
              // keeps its words whole ("Emma wird 9", never letter by letter).
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final title = WholeWordsText(
                    countdownTitle(l10n, c, viewer: actor, today: today),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  );
                  final when = Text(
                    countdownWhen(l10n, c, today),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  );
                  final narrow = constraints.maxWidth < 420;
                  return Row(
                    children: [
                      _icon(c, 44),
                      const SizedBox(width: Tokens.space3),
                      Expanded(
                        child: narrow
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [title, when],
                              )
                            : title,
                      ),
                      if (!narrow) when,
                    ],
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

/// The wall's Vorfreude: the nearest two, small, in the footer. Nothing when there is
/// nothing to look forward to.
///
/// Says less before it ends in an ellipsis: both in full, both short ("🎂 Emma · in 3
/// Tagen": the cake already says whose birthday), the nearest in full, the nearest
/// short. [FirstThatFits] measures them, because the footer asks its children for
/// their intrinsic height, which a LayoutBuilder cannot answer.
class BoardCountdowns extends ConsumerWidget {
  const BoardCountdowns({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = ref.watch(ritualTodayProvider);
    final all = ref.watch(countdownsProvider);
    if (all.isEmpty) return const SizedBox.shrink();
    final ink = Theme.of(context).colorScheme.onSurface;
    final two = all.take(2).toList();
    final one = all.take(1).toList();
    return Semantics(
      label: l10n.todayLookingForward,
      container: true,
      child: FirstThatFits(
        children: [
          if (two.length > 1) ...[
            _strip(l10n, today, two, ink, short: false),
            _strip(l10n, today, two, ink, short: true),
          ],
          _strip(l10n, today, one, ink, short: false),
          _strip(l10n, today, one, ink, short: true),
        ],
      ),
    );
  }

  Widget _strip(
    AppLocalizations l10n,
    DateTime today,
    List<Countdown> list,
    Color ink, {
    required bool short,
  }) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (i, c) in list.indexed) ...[
        if (i > 0) const SizedBox(width: 20),
        _icon(c, 30),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            short
                ? '${_shortTitle(l10n, c)} · ${countdownWhen(l10n, c, today, sleeps: false)}'
                : '${countdownTitle(l10n, c)} · ${countdownWhen(l10n, c, today)}',
            style: boardUi(24, weight: FontWeight.w600, color: ink),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            softWrap: false,
          ),
        ),
      ],
    ],
  );

  /// A birthday by its name alone: the cake beside it says the rest.
  static String _shortTitle(AppLocalizations l10n, Countdown c) =>
      c.kind == CountdownKind.birthday ? c.title : countdownTitle(l10n, c);
}

/// One line on Today: the nearest countdown within the horizon.
class TodayCountdown extends ConsumerWidget {
  const TodayCountdown({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = ref.watch(ritualTodayProvider);
    // The trip card above already says how long until the trip: its own calendar entry is
    // not shown a second time (the wall and the kids' home still look forward to it).
    // With the trips off there is no such card (ADR-024 `uses`).
    final tripId = ref.watch(moduleOnProvider('trips'))
        ? ref.watch(tripTodayProvider.select((t) => t?.trip.id))
        : null;
    final c = ref
        .watch(countdownsProvider)
        .where((c) => tripId == null || c.tripId != tripId)
        .firstOrNull;
    if (c == null) return const SizedBox.shrink();
    // A child reading the adult register is spoken to on their own birthday.
    final child = ref.watch(actingMemberProvider);
    return Card(
      child: ListTile(
        leading: _icon(c, 32),
        title: Text(
          countdownTitle(
            l10n,
            c,
            viewer: child != null && child.isChild ? child.id : null,
            today: today,
          ),
        ),
        subtitle: Text(l10n.todayLookingForward),
        trailing: Text(
          countdownWhen(l10n, c, today, sleeps: false),
          style: Theme.of(context).textTheme.titleSmall,
        ),
      ),
    );
  }
}
