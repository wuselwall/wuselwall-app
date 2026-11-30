import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/palette.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/async_value_view.dart';
import 'package:wuselwall/features/board/ui/board_format.dart';
import 'package:wuselwall/features/kid/application/kid_logic.dart';
import 'package:wuselwall/features/kid/application/kid_providers.dart';
import 'package:wuselwall/features/kid/ui/kid_widgets.dart';
import 'package:wuselwall/features/school/application/school_providers.dart';
import 'package:wuselwall/features/school/domain/school_models.dart';
import 'package:wuselwall/features/school/ui/school_icons.dart';

// School in the kid register (specs/15, specs/09): the card on a child's day, what to
// pack, and the simple view's lessons of one day. The kid pages place them through
// their slots (contributions/kid.dart).

/// Today's school as one card, from `school-week` (today and tomorrow in one call):
/// the hours, the lesson running now and the changes. A tap opens the timetable tab,
/// where the lessons are; *Mein Tag* does not list them twice. What to pack for
/// tomorrow (the lessons' equipment and the things noted for the day, specs/15) is a
/// footer. A child without a timetable sees only that footer, when there is one.
class KidSchoolSection extends ConsumerWidget {
  const KidSchoolSection({
    required this.actor,
    required this.onOpen,
    super.key,
  });

  final String actor;

  /// Opens the timetable tab.
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final today = ref.watch(kidTodayProvider);
    final tomorrow = kidTomorrowOf(today);
    final minutes = ref.watch(kidMinutesProvider);
    final week = ref.watch(schoolWeekProvider((today, tomorrow)));

    return AsyncValueView<SchoolWeek>(
      value: week,
      onRetry: () => ref.invalidate(schoolWeekProvider((today, tomorrow))),
      data: (w) {
        final needs = w.toBringOf(actor, tomorrow);
        if (w.timetableOf(actor) == null) {
          return needs.isEmpty ? const SizedBox.shrink() : KidPackCard(needs);
        }
        final day = w.dayOf(actor, today);
        final summary = kidSchoolSummary(day, minutes);
        final lines = summary == null
            ? [
                day?.holidayName != null
                    ? l10n.kidHoliday(day!.holidayName!)
                    : l10n.kidNoSchoolToday,
              ]
            : [
                '${context.time(summary.starts)}\u00A0–\u00A0'
                    '${context.time(summary.ends)}',
                if (summary.now case final subject?)
                  l10n.kidSchoolNowSubject(subject),
                if (summary.changes > 0) l10n.kidSchoolChanges(summary.changes),
              ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KidSectionTitle(l10n.kidSchoolTitle),
            Semantics(
              button: true,
              label: lines.join(', '),
              excludeSemantics: true,
              child: KidCard(
                onTap: onOpen,
                child: Row(
                  children: [
                    const Icon(Icons.school_rounded, size: 40),
                    const SizedBox(width: Tokens.space3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lines.first,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontFamily: summary == null
                                  ? null
                                  : Tokens.fontNumeric,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          for (final line in lines.skip(1))
                            Text(line, style: theme.textTheme.bodyLarge),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, size: 32),
                  ],
                ),
              ),
            ),
            if (needs.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: Tokens.space3),
                child: KidPackCard(needs),
              ),
          ],
        );
      },
    );
  }
}

/// What to pack, on the lemon paper: "Morgen brauchst du: …" on today's page, and
/// "Du brauchst: …" where the page is about the day itself (the simple view's days
/// ahead).
class KidPackCard extends StatelessWidget {
  const KidPackCard(this.needs, {this.forTomorrow = true, super.key});

  final List<String> needs;

  /// Whether [needs] are tomorrow's, seen from today.
  final bool forTomorrow;

  @override
  Widget build(BuildContext context) => KidCard(
    color: context.ww.paper(
      PaperTints.tints.firstWhere((t) => t.key == 'lemon'),
    ),
    child: Row(
      children: [
        const Icon(Icons.backpack_rounded, size: 32),
        const SizedBox(width: Tokens.space3),
        Expanded(
          child: Text(
            forTomorrow
                ? context.l10n.kidTomorrowNeeds(needs.join(', '))
                : context.l10n.kidSimpleNeeds(needs.join(', ')),
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

/// School on [day] as one card: the hours, on today the lesson running now, and the
/// changes. A tap shows the day's lessons. Under it what to pack: on today what
/// tomorrow needs, on another day what that day needs. A child without a timetable
/// has only that, when something is noted.
class KidSimpleSchool extends ConsumerWidget {
  const KidSimpleSchool({
    required this.actor,
    required this.day,
    required this.isToday,
    required this.range,
    required this.onLessons,
    super.key,
  });

  final String actor;
  final DateTime day;
  final bool isToday;

  /// The days asked for in one call: the child's days and the one after.
  final (DateTime, DateTime) range;
  final VoidCallback onLessons;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final w = ref.watch(schoolWeekProvider(range)).value;
    // While it loads there is no card; a failure shows on the chores above already.
    if (w == null) return const SizedBox.shrink();
    // The lessons' equipment and the things noted for the day (specs/15): on today
    // tomorrow's, to pack tonight; on another day that day's own.
    final needs = w.toBringOf(actor, isToday ? kidTomorrowOf(day) : day);
    if (w.timetableOf(actor) == null) {
      return needs.isEmpty
          ? const SizedBox.shrink()
          : KidPackCard(needs, forTomorrow: isToday);
    }
    final school = w.dayOf(actor, day);
    final summary = kidSchoolSummary(
      school,
      isToday ? ref.watch(kidMinutesProvider) : -1,
    );
    final lines = summary == null
        ? [
            school?.holidayName != null
                ? l10n.kidHoliday(school!.holidayName!)
                : isToday
                ? l10n.kidNoSchoolToday
                : l10n.kidSimpleNoSchool,
          ]
        : [
            '${context.time(summary.starts)} – '
                '${context.time(summary.ends)}',
            if (summary.now case final subject?)
              l10n.kidSchoolNowSubject(subject),
            if (summary.changes > 0) l10n.kidSchoolChanges(summary.changes),
          ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: summary != null,
          label: [l10n.scheduleNavLabel, ...lines].join(', '),
          excludeSemantics: true,
          child: KidCard(
            key: const ValueKey('kid-simple-school'),
            onTap: summary == null ? null : onLessons,
            child: Row(
              children: [
                const Icon(Icons.school_rounded, size: 40),
                const SizedBox(width: Tokens.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (summary != null)
                        Text(
                          l10n.scheduleNavLabel,
                          style: theme.textTheme.bodyLarge,
                        ),
                      Text(
                        lines.first,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontFamily: summary == null
                              ? null
                              : Tokens.fontNumeric,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      for (final line in lines.skip(1))
                        Text(line, style: theme.textTheme.bodyLarge),
                    ],
                  ),
                ),
                if (summary != null)
                  const Icon(Icons.chevron_right_rounded, size: 32),
              ],
            ),
          ),
        ),
        if (needs.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: Tokens.space3),
            child: KidPackCard(needs, forTomorrow: isToday),
          ),
      ],
    );
  }
}

/// The lessons of [day], one card each, as on the older children's timetable tab.
class KidSimpleLessons extends ConsumerWidget {
  const KidSimpleLessons({required this.actor, required this.day, super.key});

  final String actor;
  final DateTime day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(kidTodayProvider);
    final week = ref.watch(schoolWeekProvider((day, day)));
    final data = ref.watch(schoolDataProvider).value;
    return ListView(
      key: const ValueKey('kid-simple-lessons'),
      padding: const EdgeInsets.all(Tokens.space4),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: Tokens.space3),
          child: Text(
            context.weekdayLong(day),
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        switch (week) {
          AsyncData<SchoolWeek>(:final value) => KidDayLessons(
            day: value.dayOf(actor, day),
            iconOf: (subject) => schoolIcon(data?.iconKeyFor(subject)),
            minutesNow: day == today ? ref.watch(kidMinutesProvider) : null,
          ),
          AsyncError() => const SizedBox.shrink(),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ],
    );
  }
}
