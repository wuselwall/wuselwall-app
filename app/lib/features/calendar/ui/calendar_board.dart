import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/emoji_picture.dart';
import 'package:wuselwall/core/ui/touch_target.dart';
import 'package:wuselwall/features/birthdays/domain/birthday_entry.dart';
import 'package:wuselwall/features/birthdays/ui/birthday_text.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/board/ui/board_format.dart';
import 'package:wuselwall/features/board/ui/board_grid.dart' show ClipFit;
import 'package:wuselwall/features/board/ui/board_primitives.dart';
import 'package:wuselwall/features/calendar/application/calendar_providers.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/calendar/domain/event_icons.dart';
import 'package:wuselwall/features/calendar/ui/busy_until_sheet.dart';
import 'package:wuselwall/features/calendar/ui/calendar_layout.dart';
import 'package:wuselwall/features/calendar/ui/calendar_tiles.dart';
import 'package:wuselwall/features/identity/domain/models.dart';

const _gutterWidth = 44.0;
const _hourHeight = 52.0;
const _minimumBlockHeight = 48.0;
// Reserve the enlarged target when assigning lanes, retaining the actual times:
// the minutes a minimum block plus its 2 px margin covers (58).
final _minimumDisplayMinutes = ((_minimumBlockHeight + 2) * 60 / _hourHeight)
    .ceil();
// A late appointment's target must remain reachable below the last hour line.
const _gridHeight =
    (gridEndHour - gridStartHour) * _hourHeight + _minimumBlockHeight;

/// One presence band row: a member's bands, one lane per member (specs/05 "Week").
const _presenceRowHeight = 30.0;

/// One row of birthdays: a cake and "Oma wird 70", read only.
const _birthdayRowHeight = 30.0;

/// One all-day action row: 48 px target plus its vertical margins.
const _allDayRowHeight = 52.0;

/// More rows than this and the pinned area scrolls on its own, within a share of the
/// board's height, so the time grid keeps room.
const _pinnedRowsBeforeCap = 3;
const _pinnedCapShare = 0.35;

/// A tap on a free time starts a new event on the half hour it falls in.
const _slotMinutes = 30;

/// The grid opens at 07:00, or an hour before the first timed appointment if earlier.
const _openHour = 7;

/// The day, three-day or week grid (specs/05 "Views"). From the top: a header per
/// column, then a pinned area (the day's birthdays, one presence lane per member who has
/// presence, then the all-day chips) that stays put while the time grid from 06:00 to
/// 22:00 scrolls under it. Weekends sit on sunken ground, like a paper calendar. A tap on
/// a free time of a day's column marks that half hour with a plus; a tap on the mark asks
/// for a new event there ([onNewEvent]). Two taps, so a touch that was meant to scroll
/// opens nothing.
class CalendarBoard extends StatefulWidget {
  const CalendarBoard({
    required this.view,
    required this.window,
    required this.members,
    required this.now,
    this.bottomClearance = 0,
    this.birthdays = const [],
    this.onNewEvent,
    super.key,
  });

  final CalendarView view;
  final OccurrenceWindow window;
  final List<Member> members;

  /// The current minute; the "now" line sits here on today's column.
  final DateTime now;

  /// The birthdays of each day of [view], the members' and the birthday list's; empty
  /// for none (a child's own calendar).
  final List<List<DayBirthday>> birthdays;

  /// Room left under the time grid's last hour, so the floating buttons never cover
  /// it once scrolled to the end.
  final double bottomClearance;

  /// Opens a new event on the given day. A date heading passes no start minute for
  /// an all-day event. The mark in the time grid passes minutes from midnight.
  final void Function(DateTime day, int? startMinute)? onNewEvent;

  @override
  State<CalendarBoard> createState() => _CalendarBoardState();
}

class _CalendarBoardState extends State<CalendarBoard> {
  // The offset is set before the first frame, so the grid never shows the top first.
  late final ScrollController _scroll = ScrollController(
    initialScrollOffset: _initialOffset(),
  );

  /// The free time marked by a first tap, waiting for the second: the day and the half
  /// hour. Gone when other days come into view.
  ({DateTime day, int minute})? _marked;

  @override
  void didUpdateWidget(CalendarBoard old) {
    super.didUpdateWidget(old);
    final marked = _marked;
    if (marked != null && !widget.view.days.contains(marked.day)) {
      _marked = null;
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _mark(DateTime day, int minute) =>
      setState(() => _marked = (day: day, minute: minute));

  void _create() {
    final marked = _marked;
    if (marked == null) return;
    setState(() => _marked = null);
    widget.onNewEvent?.call(marked.day, marked.minute);
  }

  /// The grid's offset for the opening view: 07:00, or an hour before the earliest
  /// timed appointment of the visible days when that is earlier.
  double _initialOffset() {
    final days = widget.view.days;
    final blocks = [
      for (final day in days) ...timedBlocksOn(day, widget.window.occurrences),
    ];
    var target = _openHour * 60;
    for (final b in blocks) {
      target = math.min(target, b.start - 60);
    }
    target = math.max(gridStartHour * 60, target);
    return _y(target);
  }

  @override
  Widget build(BuildContext context) {
    final days = widget.view.days;
    final today = dateOnly(widget.now);
    final occurrences = widget.window.occurrences;
    final pinned = _PinnedPlan.of(
      days,
      occurrences,
      widget.members,
      widget.birthdays,
    );

    final board = LayoutBuilder(
      builder: (context, constraints) {
        final maxHeight = constraints.maxHeight;
        final cap = pinned.rowCount > _pinnedRowsBeforeCap && maxHeight.isFinite
            ? maxHeight * _pinnedCapShare
            : double.infinity;
        // The page's end margin: a day's events stop short of the screen edge
        // instead of running into it; the hour gutter is the start margin.
        return Padding(
          padding: const EdgeInsetsDirectional.only(end: Tokens.space2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DayHeaders(
                days: days,
                today: today,
                onNewEvent: widget.onNewEvent,
              ),
              if (!pinned.isEmpty)
                _Pinned(
                  plan: pinned,
                  days: days,
                  members: widget.members,
                  now: widget.now,
                  visibleHeight: math.min(pinned.height, cap),
                ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: EdgeInsets.only(bottom: widget.bottomClearance),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _HourLabels(),
                      for (final day in days)
                        Expanded(
                          child: _TimeCell(
                            day: day,
                            blocks: timedBlocksOn(
                              day,
                              occurrences,
                              minimumDisplayMinutes: _minimumDisplayMinutes,
                            ),
                            members: widget.members,
                            now: widget.now,
                            isToday: dateOnly(day) == today,
                            markedMinute: _marked?.day == dateOnly(day)
                                ? _marked!.minute
                                : null,
                            onMark: widget.onNewEvent == null
                                ? null
                                : (minute) => _mark(dateOnly(day), minute),
                            onCreate: _create,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    return Stack(
      children: [
        board,
        if (occurrences.isEmpty)
          Center(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    context.l10n.calendarEmpty,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(color: context.ww.ink2),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DayHeaders extends StatelessWidget {
  const _DayHeaders({
    required this.days,
    required this.today,
    required this.onNewEvent,
  });

  final List<DateTime> days;
  final DateTime today;
  final void Function(DateTime, int?)? onNewEvent;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const SizedBox(width: _gutterWidth),
      for (final day in days)
        Expanded(
          child: _DayHeader(
            day: day,
            isToday: dateOnly(day) == today,
            single: days.length == 1,
            narrow: days.length >= 7,
            onNewAllDayEvent: onNewEvent == null
                ? null
                : () => onNewEvent!(dateOnly(day), null),
          ),
        ),
    ],
  );
}

class _DayHeader extends ConsumerWidget {
  const _DayHeader({
    required this.day,
    required this.isToday,
    required this.single,
    required this.narrow,
    required this.onNewAllDayEvent,
  });

  final DateTime day;
  final bool isToday;
  final bool single;
  final bool narrow;
  final VoidCallback? onNewAllDayEvent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final ww = context.ww;
    final text = Theme.of(context).textTheme;
    final accent = isToday ? cs.primary : null;
    final l10n = context.l10n;
    void openBusyUntil() => showBusyUntilSheet(context, ref, day);
    final tap = onNewAllDayEvent ?? openBusyUntil;
    final hint = onNewAllDayEvent == null ? l10n.busyTitle : l10n.eventAllDay;
    return Tooltip(
      message: hint,
      triggerMode: TooltipTriggerMode.manual,
      excludeFromSemantics: true,
      child: Semantics(
        container: true,
        excludeSemantics: true,
        button: true,
        label: context.fullDate(day),
        hint: hint,
        onTap: tap,
        customSemanticsActions: onNewAllDayEvent == null
            ? null
            : {CustomSemanticsAction(label: l10n.busyTitle): openBusyUntil},
        child: InkWell(
          excludeFromSemantics: true,
          onTap: tap,
          onLongPress: onNewAllDayEvent == null ? null : openBusyUntil,
          child: TouchTarget(
            child: Center(
              heightFactor: 1,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: single
                    ? Text(
                        context.fullDate(day),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleSmall?.copyWith(
                          color: accent ?? cs.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            context.weekdayShort(day),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.labelMedium?.copyWith(
                              color: accent ?? ww.ink2,
                            ),
                          ),
                          Text(
                            narrow ? '${day.day}' : context.dayMonth(day),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleSmall?.copyWith(
                              color: accent ?? cs.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Whether [day] is a Saturday or Sunday.
bool _isWeekend(DateTime day) =>
    day.weekday == DateTime.saturday || day.weekday == DateTime.sunday;

/// An occurrence over the visible columns: [first]..[last] are column indexes, [row]
/// the sub-row it is packed into.
class _Span {
  _Span(this.occurrence, this.first, this.last);

  final Occurrence occurrence;
  final int first;
  final int last;
  int row = 0;
}

/// The presence bands of one member, packed into sub-rows so overlapping bands of the
/// same member stack instead of covering each other.
class _Lane {
  _Lane(this.memberId);

  /// The first attendee; null for presence nobody attends.
  final String? memberId;
  final spans = <_Span>[];
  int rows = 1;
}

/// What the pinned area shows for the visible columns. Built once per frame from the
/// window, so the lanes and rows are the same whatever the scroll position.
class _PinnedPlan {
  _PinnedPlan._(this.lanes, this.chips, this.chipRows, this.birthdays);

  factory _PinnedPlan.of(
    List<DateTime> days,
    List<Occurrence> occurrences,
    List<Member> members,
    List<List<DayBirthday>> birthdays,
  ) {
    final origin = dateOnly(days.first);
    final last = days.length - 1;

    // Visible columns covered by [o], or null when it misses them all.
    _Span? spanOf(Occurrence o) {
      final from = dateOnly(o.localStartDate);
      final to = dateOnly(o.localEndDate);
      if (to.isBefore(origin) || from.isAfter(dateOnly(days.last))) return null;
      return _Span(
        o,
        math.max(0, _dayIndex(from, origin)),
        math.min(last, _dayIndex(to, origin)),
      );
    }

    final order = {for (var i = 0; i < members.length; i++) members[i].id: i};
    final lanes = <String?, _Lane>{};
    final chips = <_Span>[];
    for (final o in occurrences) {
      if (o.isPresence) {
        final span = spanOf(o);
        if (span == null) continue;
        final key = o.attendeeIds.isEmpty ? null : o.attendeeIds.first;
        lanes.putIfAbsent(key, () => _Lane(key)).spans.add(span);
      } else if (o.allDay) {
        final span = spanOf(o);
        if (span != null) chips.add(span);
      }
    }

    int rank(_Lane l) =>
        l.memberId == null ? 1 << 30 : (order[l.memberId] ?? 1 << 29);
    final laneList = lanes.values.toList()
      ..sort((a, b) => rank(a).compareTo(rank(b)));
    for (final lane in laneList) {
      lane.rows = _packRows(lane.spans);
    }
    final chipRows = _packRows(chips);
    return _PinnedPlan._(laneList, chips, chipRows, [
      for (var i = 0; i < days.length; i++)
        i < birthdays.length ? birthdays[i] : const <DayBirthday>[],
    ]);
  }

  final List<_Lane> lanes;
  final List<_Span> chips;
  final int chipRows;

  /// Each visible day's birthdays.
  final List<List<DayBirthday>> birthdays;

  /// The most birthdays one of the days has.
  int get birthdayRows =>
      birthdays.fold(0, (rows, day) => math.max(rows, day.length));

  bool get isEmpty => lanes.isEmpty && chips.isEmpty && birthdayRows == 0;

  /// Rows the user sees: a lane is one row, however many sub-rows it needs.
  int get rowCount => birthdayRows + lanes.length + chipRows;

  double get height =>
      birthdayRows * _birthdayRowHeight +
      lanes.fold(0.0, (h, l) => h + l.rows * _presenceRowHeight) +
      chipRows * _allDayRowHeight;
}

/// Whole days from [origin] to [day], by calendar date, so a time change in between
/// does not shift the count.
int _dayIndex(DateTime day, DateTime origin) => DateTime.utc(
  day.year,
  day.month,
  day.day,
).difference(DateTime.utc(origin.year, origin.month, origin.day)).inDays;

/// Greedy packing: each span takes the first sub-row whose last span has ended before
/// it starts. Returns the number of sub-rows.
int _packRows(List<_Span> spans) {
  spans.sort(
    (a, b) => a.first != b.first
        ? a.first.compareTo(b.first)
        : b.last.compareTo(a.last),
  );
  final rowEnds = <int>[];
  for (final s in spans) {
    var row = rowEnds.indexWhere((end) => end < s.first);
    if (row == -1) {
      row = rowEnds.length;
      rowEnds.add(s.last);
    } else {
      rowEnds[row] = s.last;
    }
    s.row = row;
  }
  return rowEnds.length;
}

/// The pinned area: a lane per member with presence, bands drawn across their days,
/// then the all-day chips. It sits between the day headers and the scrolling grid.
class _Pinned extends StatelessWidget {
  const _Pinned({
    required this.plan,
    required this.days,
    required this.members,
    required this.now,
    required this.visibleHeight,
  });

  final _PinnedPlan plan;
  final List<DateTime> days;
  final List<Member> members;
  final DateTime now;

  /// Less than the plan's height when the area scrolls.
  final double visibleHeight;

  @override
  Widget build(BuildContext context) {
    final ww = context.ww;
    final cs = Theme.of(context).colorScheme;
    final content = LayoutBuilder(
      builder: (context, constraints) {
        final colWidth = (constraints.maxWidth - _gutterWidth) / days.length;
        double left(int i) => _gutterWidth + i * colWidth;
        final children = <Widget>[
          // Weekend ground first, under everything.
          for (var i = 0; i < days.length; i++)
            if (_isWeekend(days[i]))
              Positioned(
                left: left(i),
                width: colWidth,
                top: 0,
                bottom: 0,
                child: ColoredBox(color: ww.sunken),
              ),
        ];

        var top = 0.0;
        // Birthdays first, as the wall's day names have them under the date.
        for (var i = 0; i < plan.birthdays.length; i++) {
          for (var r = 0; r < plan.birthdays[i].length; r++) {
            children.add(
              Positioned(
                left: left(i) + 1,
                width: colWidth - 2,
                top: r * _birthdayRowHeight + 2,
                height: _birthdayRowHeight - 4,
                child: _BirthdayChip(
                  birthday: plan.birthdays[i][r],
                  narrow: colWidth < narrowColumn,
                ),
              ),
            );
          }
        }
        top += plan.birthdayRows * _birthdayRowHeight;
        for (final lane in plan.lanes) {
          final color = _colourOfMember(lane.memberId, members);
          final laneHeight = lane.rows * _presenceRowHeight;
          if (color != null) {
            final member = members.firstWhere((m) => m.id == lane.memberId);
            children.add(
              Positioned(
                left: 0,
                width: _gutterWidth,
                top: top,
                height: laneHeight,
                child: Center(
                  child: MemberDot(
                    memberColor: color,
                    size: 8,
                    semanticLabel: member.displayName,
                  ),
                ),
              ),
            );
          }
          for (final s in lane.spans) {
            final o = s.occurrence;
            final width = (s.last - s.first + 1) * colWidth - 2;
            children.add(
              Positioned(
                left: left(s.first) + 1,
                width: width,
                top: top + s.row * _presenceRowHeight + 2,
                height: _presenceRowHeight - 4,
                child: ClipFit(
                  child: _Named(
                    name: width < narrowColumn
                        ? [
                            o.title,
                            for (final m in members)
                              if (o.attendeeIds.contains(m.id)) m.displayName,
                          ].join(' · ')
                        : null,
                    child: PresenceBandView(
                      state: o.presenceState ?? PresenceState.working,
                      memberColor: color ?? cs.onSurfaceVariant,
                      // A band one narrow day wide shows the title's first letter
                      // ("D" for Dienst): a word would show as "Die…", nothing at
                      // all as an empty bar; the tooltip names it whole.
                      label: width < narrowColumn
                          ? initialOf(o.title)
                          : o.title,
                      openStart: o.localStartDate.isBefore(
                        dateOnly(days.first),
                      ),
                      openEnd: o.localEndDate.isAfter(dateOnly(days.last)),
                      tentative: o.isTentative,
                      dense: true,
                      fontSize:
                          Theme.of(context).textTheme.bodySmall?.fontSize ?? 12,
                    ),
                  ),
                ),
              ),
            );
          }
          top += laneHeight;
        }

        if (plan.chips.isNotEmpty) {
          children.add(
            Positioned(
              left: 0,
              width: _gutterWidth,
              top: top,
              height: plan.chipRows * _allDayRowHeight,
              // "ganztägig" does not fit the hour gutter ("ganzt…"): a mark with the
              // word as its tooltip and label.
              child: Padding(
                padding: const EdgeInsets.only(top: 3, right: 6),
                child: Align(
                  alignment: Alignment.topRight,
                  child: Tooltip(
                    message: context.l10n.boardAllDay,
                    child: Semantics(
                      label: context.l10n.boardAllDay,
                      excludeSemantics: true,
                      child: Icon(
                        Icons.calendar_view_day_outlined,
                        size: 16,
                        color: ww.ink3,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          for (final s in plan.chips) {
            children.add(
              Positioned(
                left: left(s.first) + 1,
                width: (s.last - s.first + 1) * colWidth - 2,
                top: top + s.row * _allDayRowHeight + 2,
                height: _allDayRowHeight - 4,
                child: OccurrenceTile(
                  occurrence: s.occurrence,
                  members: members,
                  now: now,
                  compact: true,
                  width: (s.last - s.first + 1) * colWidth - 2,
                ),
              ),
            );
          }
        }

        return SizedBox(
          width: constraints.maxWidth,
          height: plan.height,
          child: Stack(children: children),
        );
      },
    );

    final area = visibleHeight < plan.height
        ? SizedBox(
            height: visibleHeight,
            child: SingleChildScrollView(child: content),
          )
        : content;
    return DecoratedBox(
      // In front: behind, the weekend's ground covers the line in its columns.
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: ww.line)),
      ),
      child: area,
    );
  }
}

/// One birthday of a day in the pinned area: a cake and "Oma wird 70". A narrow column
/// shows the cake alone; the tooltip and the screen reader keep the words.
class _BirthdayChip extends StatelessWidget {
  const _BirthdayChip({required this.birthday, required this.narrow});

  final DayBirthday birthday;
  final bool narrow;

  @override
  Widget build(BuildContext context) {
    final text = dayBirthdayText(context.l10n, birthday);
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurface,
      fontWeight: FontWeight.w600,
    );
    return Tooltip(
      message: text,
      excludeFromSemantics: true,
      child: Semantics(
        label: text,
        excludeSemantics: true,
        child: ClipFit(
          child: Row(
            mainAxisAlignment: narrow
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            children: [
              if (!narrow) const SizedBox(width: 4),
              EmojiPicture(eventIconAsset('cake')!, size: 16),
              if (!narrow) ...[
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HourLabels extends StatelessWidget {
  const _HourLabels();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: context.ww.ink3);
    return SizedBox(
      width: _gutterWidth,
      height: _gridHeight,
      child: Stack(
        children: [
          for (var h = gridStartHour; h < gridEndHour; h++)
            Positioned(
              top: (h - gridStartHour) * _hourHeight + 2,
              left: 0,
              right: 6,
              child: Text(
                context.shortTime(TimeOfDay(hour: h, minute: 0)),
                textAlign: TextAlign.right,
                style: style,
              ),
            ),
        ],
      ),
    );
  }
}

class _TimeCell extends StatelessWidget {
  const _TimeCell({
    required this.day,
    required this.blocks,
    required this.members,
    required this.now,
    required this.isToday,
    this.markedMinute,
    this.onMark,
    this.onCreate,
  });

  final DateTime day;
  final List<DayBlock> blocks;
  final List<Member> members;
  final DateTime now;
  final bool isToday;

  /// The half hour of this day a first tap marked, in minutes from midnight.
  final int? markedMinute;

  /// A free time was tapped: its half hour. Null: the free room does nothing.
  final void Function(int startMinute)? onMark;

  /// The mark was tapped.
  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) {
    final ww = context.ww;
    final cs = Theme.of(context).colorScheme;
    final nowMinute = now.hour * 60 + now.minute;
    final showNow =
        isToday &&
        nowMinute >= gridStartHour * 60 &&
        nowMinute <= gridEndHour * 60;
    final onMark = this.onMark;
    final marked = markedMinute;
    return SizedBox(
      height: _gridHeight,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _isWeekend(day) ? ww.sunken : null,
          border: Border(left: BorderSide(color: ww.line)),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return Stack(
              children: [
                // Under the appointments: only the free room takes the tap. It adds
                // no semantics (the appointments inside would be controls within a
                // control); the mark it places is the control.
                if (onMark != null)
                  Positioned.fill(
                    child: GestureDetector(
                      key: ValueKey('calendar-free-${isoDate(day)}'),
                      behavior: HitTestBehavior.opaque,
                      excludeFromSemantics: true,
                      onTapUp: (tap) => onMark(_slotAt(tap.localPosition.dy)),
                    ),
                  ),
                for (var h = gridStartHour; h <= gridEndHour; h++)
                  Positioned(
                    top: _y(h * 60),
                    left: 0,
                    right: 0,
                    child: Container(height: 1, color: ww.line),
                  ),
                for (final b in blocks)
                  Positioned(
                    top: _y(b.start) + 1,
                    height: _blockHeight(b),
                    left: width * b.lane / b.lanes + 1,
                    width: width / b.lanes - 2,
                    child: OccurrenceTile(
                      occurrence: b.occurrence,
                      members: members,
                      now: now,
                      width: width / b.lanes - 2,
                      height: _blockHeight(b),
                    ),
                  ),
                if (marked != null)
                  Positioned(
                    top: _y(marked) + 1,
                    height: _minimumBlockHeight,
                    left: 1,
                    right: 1,
                    child: _NewEventMark(
                      label:
                          '${context.l10n.calendarNewEvent}, '
                          '${context.time(TimeOfDay(hour: marked ~/ 60, minute: marked % 60))}',
                      onTap: onCreate,
                    ),
                  ),
                if (showNow)
                  Positioned(
                    top: _y(nowMinute),
                    left: 0,
                    right: 0,
                    height: 2,
                    child: ColoredBox(color: cs.primary),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The mark a first tap leaves on a free time: a plus, in the place and at the height of
/// an hour-long appointment's touch target. A tap on it starts the new event.
class _NewEventMark extends StatelessWidget {
  const _NewEventMark({required this.label, required this.onTap});

  /// "Neuer Termin, 09:30", for the tooltip and the screen reader.
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        container: true,
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: Material(
          key: const ValueKey('calendar-new-event-mark'),
          color: cs.primaryContainer,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: cs.primary),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            excludeFromSemantics: true,
            onTap: onTap,
            child: Center(child: Icon(Icons.add, color: cs.onPrimaryContainer)),
          ),
        ),
      ),
    );
  }
}

/// A block's height: its span, with at least a 48 px touch target.
double _blockHeight(DayBlock b) {
  final span = _y(b.end) - _y(b.start) - 2;
  return math.max(span, _minimumBlockHeight);
}

/// The half hour a y offset on the grid falls in, in minutes from midnight. The room
/// under the last hour line belongs to the day's last half hour.
int _slotAt(double y) {
  final minute = gridStartHour * 60 + (y / _hourHeight * 60).floor();
  final slot = minute - minute % _slotMinutes;
  return slot.clamp(gridStartHour * 60, gridEndHour * 60 - _slotMinutes);
}

/// Minutes from midnight to a y offset on the grid.
double _y(int minute) => (minute - gridStartHour * 60) / 60 * _hourHeight;

/// A narrow band or chip without its words keeps them as a tooltip.
class _Named extends StatelessWidget {
  const _Named({required this.name, required this.child});

  /// Null where the words are shown.
  final String? name;
  final Widget child;

  @override
  Widget build(BuildContext context) => switch (name) {
    final name? => Tooltip(message: name, child: child),
    null => child,
  };
}

/// The member colour of a lane's member, or null when nobody attends.
Color? _colourOfMember(String? memberId, List<Member> members) {
  if (memberId == null) return null;
  for (final m in members) {
    if (m.id == memberId) return m.color;
  }
  return null;
}
