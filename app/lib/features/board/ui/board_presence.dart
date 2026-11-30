import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/time/clock.dart';
import 'package:wuselwall/features/board/application/board_slots.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/board/ui/board_bands.dart';
import 'package:wuselwall/features/board/ui/board_format.dart';
import 'package:wuselwall/features/board/ui/board_geometry.dart';
import 'package:wuselwall/features/board/ui/board_grid.dart';
import 'package:wuselwall/features/board/ui/board_primitives.dart';
import 'package:wuselwall/features/board/ui/details/board_details.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/identity/ui/guardian_gate.dart';

/// Zone "Wer ist wo": one equal-height row per member, in household order. Children
/// show their school span; adults show their usual week quietly and their deviations
/// as bands (specs/09 "The zones").
class PresenceRows extends StatelessWidget {
  const PresenceRows({required this.frame, super.key});

  final BoardFrame frame;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final member in frame.board.members)
        Expanded(
          child: _MemberRow(frame: frame, member: member),
        ),
    ],
  );
}

/// Rows shorter than this put each day's content on one line.
const _compactRowHeight = 60.0;

class _MemberRow extends ConsumerWidget {
  const _MemberRow({required this.frame, required this.member});

  final BoardFrame frame;
  final BoardMember member;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Today's usual slot follows the clock; once a minute is often enough.
    final nowMinutes = ref.watch(
      nowProvider.select((now) => now.hour * 60 + now.minute),
    );
    // A child under twelve has no week sheet of their own: their name opens their
    // simple view, which takes the wall until they leave it (specs/09 "The simple
    // view"). For an adult who has chosen their name it stays the timetable, where
    // they note what the child has to bring (specs/15).
    final acting = ref.watch(actingMemberProvider);
    final adultHere = acting != null && !acting.isChild;
    final members = ref.watch(membersProvider).value ?? const <Member>[];
    final young =
        members
            .where((m) => m.id == member.id)
            .firstOrNull
            ?.isYoungChildOn(ref.watch(todayProvider)) ??
        false;
    // A child's week as a module shows it (the Stundenplan); without one, their week
    // like an adult's.
    final childWeek = ref.slot(boardChildWeekSlot).firstOrNull;
    return _build(
      context,
      nowMinutes,
      childWeek: childWeek,
      openSimpleView: young && !adultHere
          ? () {
              guardianStepDown(ref);
              ref.read(actingProfileProvider.notifier).select(member.id);
            }
          : null,
    );
  }

  Widget _build(
    BuildContext context,
    int nowMinutes, {
    BoardChildWeek? childWeek,
    VoidCallback? openSimpleView,
  }) => LayoutBuilder(
    builder: (context, constraints) {
      final board = frame.board;
      final rowHeight = constraints.maxHeight;
      final compact = rowHeight < _compactRowHeight;
      final runs = bandRuns(board, member.id);
      final bandDays = {
        for (final r in runs)
          for (var i = r.first; i <= r.last; i++) i,
      };
      final mc = context.ww.member(member.color);
      final ink = Theme.of(context).colorScheme.onSurface;
      final name = context.memberName(board, member);

      void openWeek() {
        if (openSimpleView != null) return openSimpleView();
        unawaited(
          member.isChild && childWeek != null
              ? childWeek(context, board, member.id)
              : openMemberWeek(context, board, member.id),
        );
      }

      // A short row cannot host separate school/care actions. The whole row is
      // the containing action, not merely its name gutter. Summaries are one
      // scaled line; full school, care and presence stay in semantics/details.
      if (rowHeight < MediaQuery.textScalerOf(context).scale(120)) {
        final summaries = <String>[];
        for (var i = 0; i < BoardGeometry.dayCount; i++) {
          final school = board.days[i].school[member.id];
          final bands = board.presenceOn(member.id, i);
          summaries.add(
            [
              if (school != null) ...[
                if (school.hasSchool)
                  context.l10n.boardSchoolSpan(
                    context.span(school.starts!, school.ends!),
                  )
                else
                  school.holidayName ?? context.l10n.boardNoSchool,
                ...school.notable,
                if (school.careUntil case final until?)
                  context.l10n.boardCareUntil(
                    school.careLabel ?? context.l10n.boardCareDefault,
                    context.shortTime(until),
                  ),
              ],
              for (final band in bands) ...[
                context.presenceLabel(band.state, band.label),
                if (band.starts case final start?) context.shortTime(start),
                if (band.ends case final end?) context.shortTime(end),
              ],
              if (bands.isEmpty)
                for (final place in board.usualOn(member.id, i))
                  context.usualLabel(place),
              if (board.days[i].busyUntil[member.id] case final until?)
                context.l10n.boardBusyUntil(context.shortTime(until)),
            ].join(' · '),
          );
        }
        return BoardTap(
          label: [
            name,
            for (var i = 0; i < summaries.length; i++)
              '${context.fullDate(board.days[i].date)}: ${summaries[i]}',
          ].join(', '),
          onTap: openWeek,
          child: BoardRow(
            geometry: frame.geometry,
            children: [
              Positioned(
                left: 12,
                width: BoardGeometry.gutter - 20,
                top: 0,
                bottom: 0,
                child: Align(
                  alignment: Alignment.centerLeft,
                  // The member's colour before the name: the legend of the event
                  // dots below (a short row has no room for the avatar).
                  child: Row(
                    children: [
                      MemberDot(
                        memberColor: member.color,
                        semanticLabel: name,
                        size: 14,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          name,
                          style: boardUi(
                            24,
                            weight: FontWeight.w700,
                            color: ink,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              for (var i = 0; i < summaries.length; i++)
                if (member.isChild ||
                    (!bandDays.contains(i) &&
                        board.usualOn(member.id, i).isEmpty))
                  spanCell(
                    frame.geometry,
                    i,
                    i,
                    Container(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color:
                            bandDays.contains(i) ||
                                (board.days[i].school[member.id]?.hasSchool ??
                                    false)
                            ? mc.tint
                            : null,
                        border: bandDays.contains(i)
                            ? Border(left: BorderSide(color: mc.ink, width: 4))
                            : null,
                      ),
                      child: switch (board.days[i].school[member.id]) {
                        final school? when school.hasSchool => Text(
                          context.span(school.starts!, school.ends!),
                          style: boardCell(24, color: ink),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        // A school's own day off by a long name ("Beweglicher
                        // Ferientag"): "schulfrei" here, the name in the details.
                        final school?
                            when school.holidayName != null &&
                                summaries[i] == school.holidayName =>
                          ShrinkText(
                            summaries[i],
                            fallback: context.l10n.boardSchoolOff,
                            style: boardCell(24, color: ink),
                          ),
                        _ => Text(
                          summaries[i],
                          style: boardCell(24, color: ink),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      },
                    ),
                  ),
              if (!member.isChild)
                ..._baselineTracks(
                  context,
                  bandDays,
                  compact: true,
                  nowMinutes: nowMinutes,
                ),
              for (final run in runs)
                if (!member.isChild ||
                    ![
                      for (var i = run.first; i <= run.last; i++)
                        if (board.days[i].school[member.id]?.hasSchool ?? false)
                          i,
                    ].isNotEmpty)
                  spanCell(
                    frame.geometry,
                    run.first,
                    run.last,
                    PresenceBandView(
                      state: run.band.state,
                      memberColor: member.color,
                      label: context.presenceLabel(
                        run.band.state,
                        run.band.label,
                      ),
                      dense: true,
                      lineHeight: 1,
                      openStart: run.band.startsBeforeWeek,
                      openEnd: run.band.endsAfterWeek,
                      tentative: run.band.tentative,
                    ),
                  ),
            ],
          ),
        );
      }

      return BoardRow(
        geometry: frame.geometry,
        children: [
          Positioned(
            left: 0,
            width: BoardGeometry.gutter,
            top: 0,
            bottom: 0,
            child: BoardTap(
              label: name,
              onTap: openWeek,
              child: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: ClipFit(
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MemberAvatar(member: member, size: 48),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          name,
                          style: boardUi(
                            26,
                            weight: FontWeight.w700,
                            color: ink,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          softWrap: false,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          for (var i = 0; i < BoardGeometry.dayCount; i++)
            if (member.isChild)
              ..._childDay(
                context,
                i,
                half: rowHeight / 2,
                bandDay: bandDays.contains(i),
                mc: mc,
                ink: ink,
              )
            else
              ..._adultDay(
                context,
                i,
                compact: compact,
                covered: bandDays.contains(i),
              ),
          if (!member.isChild)
            ..._baselineTracks(
              context,
              bandDays,
              compact: compact,
              nowMinutes: nowMinutes,
            ),
          for (final run in runs)
            ..._bandWidgets(
              context,
              run,
              compact: compact,
              half: rowHeight / 2,
              mc: mc,
              onTap: openWeek,
            ),
        ],
      );
    },
  );

  /// A child's day: the school span as a chip, or "frei" / the holiday's name. When a
  /// band covers the day, the chip takes the upper half and the band the lower.
  List<Widget> _childDay(
    BuildContext context,
    int i, {
    required double half,
    required bool bandDay,
    required MemberColors mc,
    required Color ink,
  }) {
    final board = frame.board;
    final g = frame.geometry;
    final l10n = context.l10n;
    final school = board.days[i].school[member.id];
    if (school == null) return const [];

    if (!school.hasSchool) {
      // A band that day (Oma, a trip) says more than "frei", and they would overlap.
      if (bandDay) return const [];
      // The day's own holiday is already named over the column: the row only says
      // "frei". A school's own free day (Ferien, a floating holiday) is named here.
      final holidayName = school.holidayName;
      final text =
          holidayName == null || holidayName == board.days[i].holiday?.name
          ? l10n.boardNoSchool
          : holidayName;
      return [
        Positioned(
          left: g.left(i),
          width: g.width(i),
          top: 0,
          bottom: 0,
          child: Padding(
            // In line with the text of a school chip.
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ShrinkText(
                text,
                // A school's own day off by a name too long for the column
                // ("Beweglicher Ferientag"): the row says "schulfrei", the child's
                // week and day details name it in full.
                fallback: text == l10n.boardNoSchool
                    ? null
                    : l10n.boardSchoolOff,
                style: boardCell(
                  24,
                  weight: FontWeight.w500,
                  color: context.ww.ink3,
                ),
              ),
            ),
          ),
        ),
      ];
    }

    final span = context.span(school.starts!, school.ends!);
    final notes = [
      ...school.notable,
      if (school.careUntil case final until?)
        // Next to a notable lesson there is room only for "Hort 15".
        (school.notable.isEmpty ? l10n.boardCareUntil : l10n.boardCareShort)(
          school.careLabel ?? l10n.boardCareDefault,
          context.shortTime(until),
        ),
    ].join(' · ');
    final ww = context.ww;

    return [
      spanCell(
        g,
        i,
        i,
        BoardTap(
          label: l10n.boardSchoolSpan(span),
          onTap: () => unawaited(openSchoolDay(context, board, member.id, i)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: mc.tint,
                borderRadius: BorderRadius.circular(8),
                border: Border(left: BorderSide(color: mc.ink, width: 4)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: ClipFit(
                  alignment: Alignment.centerLeft,
                  child: _SchoolText(
                    span: span,
                    notes: notes,
                    ink: ink,
                    ink2: ww.ink2,
                    // Compact rows keep span and notes on one line.
                    oneLine: half * 2 < _compactRowHeight,
                  ),
                ),
              ),
            ),
          ),
        ),
        top: 4,
        bottom: bandDay ? half : 4,
      ),
    ];
  }

  /// An adult's day without a band: the tap target and the "Termine bis …" line. The
  /// baseline itself is drawn across the day's run by [_baselineTracks]. A short row
  /// has no room for the busy line; the member's week detail still shows it.
  List<Widget> _adultDay(
    BuildContext context,
    int i, {
    required bool compact,
    required bool covered,
  }) {
    if (covered) return const [];
    final board = frame.board;
    final busy = board.days[i].busyUntil[member.id];
    return [
      spanCell(
        frame.geometry,
        i,
        i,
        BoardTap(
          // The member's row is what the cell belongs to: name the member too.
          label: context.l10n.boardMemberDay(
            member.displayName,
            context.fullDate(board.days[i].date),
          ),
          onTap: () => unawaited(openMemberWeek(context, board, member.id)),
          child: busy == null || compact
              ? const SizedBox.expand()
              : Align(
                  alignment: Alignment.bottomLeft,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 8, 4),
                    child: _BusyLine(until: busy),
                  ),
                ),
        ),
      ),
    ];
  }

  /// The usual week as quiet tracks, labelled once per run (specs/09 "Why only the
  /// deviation is loud"): five "Homeoffice" chips in a row would be louder than the one
  /// day that differs. Days with the same single whole-day place share a track; a day
  /// of slots gets its own, showing one slot (today the current one) and a "+n".
  List<Widget> _baselineTracks(
    BuildContext context,
    Set<int> bandDays, {
    required bool compact,
    required int nowMinutes,
  }) {
    final board = frame.board;
    final shown = [
      for (var i = 0; i < BoardGeometry.dayCount; i++)
        bandDays.contains(i)
            ? null
            : board.usualShownOn(member.id, i, nowMinutes: nowMinutes),
    ];
    bool joins(int a, int b) {
      final x = shown[a];
      final y = shown[b];
      return x != null &&
          y != null &&
          x.more == 0 &&
          y.more == 0 &&
          x.place.isWholeDay &&
          x.place.sameAs(y.place);
    }

    final tracks = <Widget>[];
    var i = 0;
    while (i < BoardGeometry.dayCount) {
      final day = shown[i];
      if (day == null) {
        i++;
        continue;
      }
      var j = i;
      while (j + 1 < BoardGeometry.dayCount && joins(j, j + 1)) {
        j++;
      }
      tracks.add(
        Positioned(
          left: frame.geometry.spanLeft(i) + 4,
          width: frame.geometry.spanWidth(i, j) - 8,
          top: compact ? 0 : 5,
          bottom: compact ? 0 : null,
          height: compact ? null : 32,
          child: IgnorePointer(
            child: Center(
              child: _BaselineTrack(
                memberColor: member.color,
                label: context.usualLabel(day.place),
                more: day.more,
              ),
            ),
          ),
        ),
      );
      i = j + 1;
    }
    return tracks;
  }

  /// One band, drawn once across its run of days, with its busy line and its "+n".
  List<Widget> _bandWidgets(
    BuildContext context,
    BandRun run, {
    required bool compact,
    required double half,
    required MemberColors mc,
    required VoidCallback onTap,
  }) {
    final board = frame.board;
    final g = frame.geometry;
    final l10n = context.l10n;
    final band = run.band;
    final startIdx = band.firstDay.difference(board.weekStart).inDays;
    final endIdx = band.lastDay.difference(board.weekStart).inDays;
    final openStart =
        run.first > startIdx || (band.startsBeforeWeek && run.first == 0);
    final openEnd = run.last < endIdx || (band.endsAfterWeek && run.last == 6);

    final busyDays = [
      for (var i = run.first; i <= run.last; i++)
        if (board.days[i].busyUntil[member.id] case final t?) (i, t),
    ];
    final start = band.starts;
    final end = band.ends;
    final timeText = start == null
        ? null
        : end == null
        ? l10n.boardFrom(context.shortTime(start))
        : context.span(start, end);
    // Short rows keep the band to one line: time and busy line join the label. Tall
    // rows give the time its own line and draw the busy line under the band.
    final busyInline = compact && busyDays.isNotEmpty
        ? l10n.boardBusyUntil(context.shortTime(busyDays.first.$2))
        : null;
    final busyBelow = !compact && busyDays.isNotEmpty;
    final label = context.presenceLabel(band.state, band.label);
    final oneLineLabel = [label, ?timeText, ?busyInline].join(' · ');

    final schoolOnRun =
        member.isChild &&
        [
          for (var i = run.first; i <= run.last; i++)
            if (board.days[i].school[member.id]?.hasSchool ?? false) i,
        ].isNotEmpty;
    // A band shares its row with a busy line or a school chip: it gets one line then.
    final oneLine = compact || busyBelow || schoolOnRun;
    // A two-line band needs nearly the whole row.
    final bandInset = compact || !oneLine ? 2.0 : 4.0;
    return [
      for (final (i, t) in busyDays)
        if (busyBelow)
          Positioned(
            left: g.left(i) + 8,
            width: g.width(i) - 16,
            bottom: 2,
            height: 26,
            child: IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.only(left: 2),
                child: _BusyLine(until: t),
              ),
            ),
          ),
      spanCell(
        g,
        run.first,
        run.last,
        BoardTap(
          label: label,
          onTap: onTap,
          // A short row gives the band almost all of its height; anything the band
          // cannot fit is clipped rather than breaking the grid.
          child: ClipFit(
            child: PresenceBandView(
              state: band.state,
              memberColor: member.color,
              label: oneLine ? oneLineLabel : label,
              detail: oneLine ? null : timeText,
              openStart: openStart,
              openEnd: openEnd,
              tentative: band.tentative,
              // Label and time share a member row: tight padding and lines.
              dense: true,
              lineHeight: 1.1,
            ),
          ),
        ),
        top: schoolOnRun ? half : bandInset,
        bottom: busyBelow ? 30 : bandInset,
        inset: 4,
      ),
      // Degradation rule 3: the other bands of a day are counted, not drawn.
      for (var i = run.first; i <= run.last; i++)
        if (board.presenceOn(member.id, i).length > 1)
          Positioned(
            left: g.left(i),
            width: g.width(i),
            top: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Align(
                alignment: Alignment.bottomRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 10, bottom: 4),
                  child: Text(
                    l10n.boardMoreCount(
                      board.presenceOn(member.id, i).length - 1,
                    ),
                    style: boardUi(
                      24,
                      weight: FontWeight.w700,
                      color: context.ww.ink2,
                    ),
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              ),
            ),
          ),
    ];
  }
}

/// A school day's span and notes: one line in short rows, two in tall ones.
class _SchoolText extends StatelessWidget {
  const _SchoolText({
    required this.span,
    required this.notes,
    required this.ink,
    required this.ink2,
    required this.oneLine,
  });

  final String span;
  final String notes;
  final Color ink;
  final Color ink2;
  final bool oneLine;

  @override
  Widget build(BuildContext context) {
    final spanStyle = boardNum(26, weight: FontWeight.w700, color: ink);
    final notesStyle = boardCell(24, weight: FontWeight.w600, color: ink2);
    if (oneLine) {
      // The span comes first and keeps its room; the notes lose their end instead.
      return Text.rich(
        TextSpan(
          children: [
            TextSpan(text: span, style: spanStyle),
            if (notes.isNotEmpty) TextSpan(text: '  $notes', style: notesStyle),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        softWrap: false,
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          span,
          style: spanStyle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          softWrap: false,
        ),
        // The notes ("Sport · Hort bis 15") shrink a little before they lose their
        // end: the Hort time is the part a parent reads the board for.
        if (notes.isNotEmpty) ShrinkText(notes, style: notesStyle),
      ],
    );
  }
}

/// A usual place drawn across a run of days: a hairline-bordered track with the
/// member's dot and the label once, in ink-2, and the day's other slots counted.
/// Quiet on purpose; never a band (specs/17).
class _BaselineTrack extends StatelessWidget {
  const _BaselineTrack({
    required this.memberColor,
    required this.label,
    this.more = 0,
  });

  final Color memberColor;
  final String label;

  /// The day's other usual slots, shown as "+n" that never loses to the label.
  final int more;

  @override
  Widget build(BuildContext context) {
    final ww = context.ww;
    return Container(
      constraints: const BoxConstraints(minHeight: 32),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: ww.sunken,
        border: Border.all(color: ww.line),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: ww.member(memberColor).ink,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          // A one-day run is narrow: the label shrinks a little before it loses its
          // end, since the baseline is never the thing to read closely.
          Expanded(
            child: ShrinkText(
              label,
              style: boardUi(
                24,
                weight: FontWeight.w500,
                color: ww.ink2,
                height: 1.1,
              ),
              minScale: 0.7,
            ),
          ),
          if (more > 0) ...[
            const SizedBox(width: 6),
            Text(
              context.l10n.boardMoreCount(more),
              style: boardUi(24, weight: FontWeight.w700, color: ww.ink2),
              maxLines: 1,
              softWrap: false,
            ),
          ],
        ],
      ),
    );
  }
}

/// "Termine bis 16:30" (FR-1.19) in the room a day column has: a clock and "bis 16:30";
/// screen readers get the whole sentence.
class _BusyLine extends StatelessWidget {
  const _BusyLine({required this.until});

  final TimeOfDay until;

  @override
  Widget build(BuildContext context) {
    final ww = context.ww;
    final time = context.shortTime(until);
    return Semantics(
      label: context.l10n.boardBusyUntil(time),
      excludeSemantics: true,
      child: Row(
        children: [
          Icon(Icons.schedule, size: 20, color: ww.ink2),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              context.l10n.boardUntil(time),
              style: boardCell(24, weight: FontWeight.w600, color: ww.ink2),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
            ),
          ),
        ],
      ),
    );
  }
}
