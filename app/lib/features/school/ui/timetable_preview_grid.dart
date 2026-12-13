import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/features/board/ui/board_format.dart';
import 'package:wuselwall/features/school/domain/school_models.dart';
import 'package:wuselwall/features/school/domain/slots.dart';
import 'package:wuselwall/features/school/domain/timetable_import.dart';
import 'package:wuselwall/features/school/ui/school_icons.dart';

/// Monday 2 January 2023 is a Monday: a date for each weekday name (1 = Monday).
DateTime weekdayDate(int weekday) =>
    DateTime(2023, 1, 2).add(Duration(days: weekday - 1));

/// A timetable as it will be saved (specs/24 "The preview"): a row per lesson and named
/// slot in the order of the day, a column per weekday in use. A lesson's row shows its
/// number, a named slot's its name; each cell the subject's short name with its name under
/// it, or the named slot's name. [subjects] are the household's, [newSubjects] the ones
/// the setup creates (with the family's decisions applied).
class TimetablePreviewGrid extends StatelessWidget {
  const TimetablePreviewGrid({
    required this.periods,
    required this.lessons,
    required this.subjects,
    this.newSubjects = const [],
    super.key,
  });

  /// The school's slots; breaks are left out, the rest shown by time.
  final List<PeriodRecord> periods;
  final List<ResolvedLesson> lessons;
  final List<SubjectRecord> subjects;
  final List<NewSubject> newSubjects;

  @override
  Widget build(BuildContext context) {
    final ww = context.ww;
    final theme = Theme.of(context);
    final rows = sortPeriods(periods.where((p) => !p.isBreak));
    final days = [
      for (var d = 1; d <= 7; d++)
        if (d <= 5 || lessons.any((l) => l.weekday == d)) d,
    ];
    final byId = {for (final s in subjects) s.id: s};
    final byKey = {for (final s in newSubjects) s.key: s};
    String label(ResolvedLesson l) {
      if (l.isNamedSlot) return l.title!;
      final id = l.subjectId;
      if (id != null) return byId[id]?.shortName ?? '?';
      return byKey[l.newSubjectKey]?.shortName ?? '?';
    }

    // The subject's name under its short name; null when the name is only the word
    // again (a new "Hort" shows once), and for a named slot.
    String? nameOf(ResolvedLesson l) {
      if (l.isNamedSlot) return null;
      final id = l.subjectId;
      final name = id != null ? byId[id]?.name : byKey[l.newSubjectKey]?.name;
      if (name == null || foldText(name) == foldText(label(l))) return null;
      return name;
    }

    TextStyle labelStyle(ResolvedLesson l) => l.isNamedSlot
        ? TextStyle(fontSize: 12, color: ww.ink2)
        : const TextStyle(fontWeight: FontWeight.w700);

    Widget parity(ResolvedLesson l) => Text(
      l.parity.toUpperCase(),
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: theme.colorScheme.primary,
      ),
    );

    Widget cell(ResolvedLesson l, bool compact) {
      // A named slot's cell only says that the slot applies that day; its name is in
      // the row's label, so nothing here is cut off.
      if (l.isNamedSlot) {
        return Icon(
          Icons.check,
          size: 18,
          color: ww.ink2,
          semanticLabel: l.title,
        );
      }
      final name = nameOf(l);
      if (compact) {
        // A vertical cell remains readable when large text makes the grid narrow.
        final compactCell = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (l.parity != 'all') parity(l),
            Text(
              label(l),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: labelStyle(l),
            ),
          ],
        );
        if (name == null && l.room == null) return compactCell;
        // No room for the name on a phone: a long press tells it, and the room.
        return Tooltip(
          message: [label(l), ?name, ?l.room].join(' · '),
          triggerMode: TooltipTriggerMode.longPress,
          child: compactCell,
        );
      }
      final id = l.subjectId;
      final row = Row(
        children: [
          if (l.parity != 'all') parity(l),
          if (id != null) ...[
            Icon(schoolIcon(byId[id]?.iconKey), size: 14),
            const SizedBox(width: 2),
          ],
          Expanded(
            child: Text(
              label(l),
              overflow: TextOverflow.ellipsis,
              style: labelStyle(l),
            ),
          ),
          if (l.room != null)
            Flexible(
              child: Text(
                l.room!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: ww.ink2),
              ),
            ),
        ],
      );
      if (name == null) return row;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          row,
          Text(
            name,
            key: ValueKey('import-cell-name-${l.weekday}-${l.period}'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: ww.ink2),
          ),
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        // The days share the width as long as each keeps a readable column; when they
        // cannot, the table is as wide as they need and scrolls sideways, with a
        // scrollbar that stays in view.
        final periodWidth = 76 * textScale;
        final dayWidth = 46 * textScale;
        final needed = periodWidth + days.length * dayWidth;
        final scrolls = needed > constraints.maxWidth;
        final compact = constraints.maxWidth < 560 || textScale > 1.2;
        return _PreviewScroller(
          scrolls: scrolls,
          child: SizedBox(
            width: scrolls ? needed : constraints.maxWidth,
            child: Table(
              border: TableBorder.all(color: ww.line),
              columnWidths: {
                0: FixedColumnWidth(periodWidth),
                for (var i = 1; i <= days.length; i++)
                  i: const FlexColumnWidth(),
              },
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                TableRow(
                  children: [
                    const SizedBox.shrink(),
                    for (final d in days)
                      Padding(
                        padding: const EdgeInsets.all(4),
                        child: Text(
                          context.weekdayShort(weekdayDate(d)),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                  ],
                ),
                for (final p in rows)
                  TableRow(
                    key: ValueKey('preview-row-${p.index}'),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Words(
                              p.name ?? '${p.index}.',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              context.span(p.starts, p.ends),
                              style: TextStyle(fontSize: 11, color: ww.ink2),
                            ),
                          ],
                        ),
                      ),
                      for (final d in days)
                        Padding(
                          padding: const EdgeInsets.all(4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final l in lessons)
                                if (l.weekday == d && l.period == p.index)
                                  cell(l, compact),
                            ],
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// [text] broken between its words only: a word wider than the room is cut off with an
/// ellipsis instead of being split in two lines.
class _Words extends StatelessWidget {
  const _Words(this.text, {this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 4,
    children: [
      for (final word in text.split(RegExp(r'\s+')))
        if (word.isNotEmpty)
          Text(
            word,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
    ],
  );
}

/// A keyboard stop inside the horizontal scroll region, with a visible focus cue. While
/// the content is wider than the room, a scrollbar always shows that there is more.
class _PreviewScroller extends StatefulWidget {
  const _PreviewScroller({required this.child, required this.scrolls});
  final Widget child;
  final bool scrolls;

  @override
  State<_PreviewScroller> createState() => _PreviewScrollerState();
}

class _PreviewScrollerState extends State<_PreviewScroller> {
  final _scroll = ScrollController();
  bool _focused = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scrollbar(
    controller: _scroll,
    thumbVisibility: widget.scrolls,
    child: SingleChildScrollView(
      controller: _scroll,
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.only(bottom: widget.scrolls ? 12 : 0),
      child: Focus(
        key: const ValueKey('import-preview-scroll-focus'),
        onFocusChange: (focused) => setState(() => _focused = focused),
        onKeyEvent: (_, event) {
          if (event is KeyUpEvent || !_scroll.hasClients) {
            return KeyEventResult.ignored;
          }
          final direction = event.logicalKey == LogicalKeyboardKey.arrowRight
              ? 1
              : event.logicalKey == LogicalKeyboardKey.arrowLeft
              ? -1
              : 0;
          if (direction == 0) return KeyEventResult.ignored;
          _scroll.jumpTo(
            (_scroll.offset + direction * 80).clamp(
              _scroll.position.minScrollExtent,
              _scroll.position.maxScrollExtent,
            ),
          );
          return KeyEventResult.handled;
        },
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: Border.all(
              width: 2,
              color: _focused
                  ? Theme.of(context).colorScheme.primary
                  : Colors.transparent,
            ),
          ),
          child: widget.child,
        ),
      ),
    ),
  );
}
