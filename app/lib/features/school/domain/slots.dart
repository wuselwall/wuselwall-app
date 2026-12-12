import 'package:flutter/foundation.dart' show immutable, setEquals;
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/school/domain/school_models.dart';

/// A school's slots as a family edits them (specs/15 "The pieces"), and the one rule that
/// turns them into the rows the server keeps (`app.school_period`).
///
/// Three kinds meet on a sheet: a lesson ("1. Lektion"), a break, and a **named slot**
/// ("Ankunft", "Verabschiedung") that is part of the day but no lesson. The server knows
/// `lesson` and `break` only, with an index of 1–15 that is unique per kind. A named slot
/// is therefore stored as a `lesson` with a label, and the numbering keeps the index of a
/// real lesson equal to the number a family reads: real lessons count 1..n by start time,
/// named slots take the indexes from 15 downward. The order on screen is by time, always.

/// The highest index the server takes, and so the most real lessons and named slots (and
/// the most breaks) one school can have.
const maxSlotIndex = 15;

/// The longest label the server stores.
const maxSlotLabel = 40;

/// The weekdays a new named slot applies to until someone says otherwise (ISO, 1 = Monday).
const defaultSlotWeekdays = <int>{1, 2, 3, 4, 5};

enum SlotKind {
  /// A counted lesson.
  lesson,

  /// A break between lessons.
  pause,

  /// A slot with a name that is no lesson ("Ankunft").
  named,
}

TimeOfDay _at(int minutes) {
  final m = minutes.clamp(0, 23 * 60 + 59);
  return TimeOfDay(hour: m ~/ 60, minute: m % 60);
}

/// One slot while it is edited: no index yet, that is [numberSlots]' business.
@immutable
class SlotDraft {
  const SlotDraft({
    required this.kind,
    required this.starts,
    required this.ends,
    this.label = '',
    this.weekdays = defaultSlotWeekdays,
    this.sheetIndex,
  });

  const SlotDraft.lesson({
    required this.starts,
    required this.ends,
    this.sheetIndex,
  }) : kind = SlotKind.lesson,
       label = '',
       weekdays = defaultSlotWeekdays;

  const SlotDraft.pause({
    required this.starts,
    required this.ends,
    this.label = '',
    this.sheetIndex,
  }) : kind = SlotKind.pause,
       weekdays = defaultSlotWeekdays;

  const SlotDraft.named({
    required this.label,
    required this.starts,
    required this.ends,
    this.weekdays = defaultSlotWeekdays,
    this.sheetIndex,
  }) : kind = SlotKind.named;

  final SlotKind kind;
  final TimeOfDay starts;
  final TimeOfDay ends;

  /// A named slot's name; optional on a break ("Znüni"); unused on a lesson.
  final String label;

  /// The weekdays a named slot applies to (ISO, 1 = Monday): the child's timetable gets
  /// one cell per day. Lessons and breaks ignore it.
  final Set<int> weekdays;

  /// The row of an imported sheet this slot stands for (the payload's period index), so
  /// the sheet's lessons still find it after its times were edited. Null for a slot the
  /// sheet does not have.
  final int? sheetIndex;

  bool get isLesson => kind == SlotKind.lesson;
  bool get isBreak => kind == SlotKind.pause;
  bool get isNamed => kind == SlotKind.named;

  int get startMinutes => minutesOf(starts);
  int get endMinutes => minutesOf(ends);

  /// The label as it would be stored: trimmed, null when empty or on a lesson.
  String? get storedLabel {
    final text = label.trim();
    return isLesson || text.isEmpty ? null : text;
  }

  SlotDraft copyWith({
    SlotKind? kind,
    TimeOfDay? starts,
    TimeOfDay? ends,
    String? label,
    Set<int>? weekdays,
  }) => SlotDraft(
    kind: kind ?? this.kind,
    starts: starts ?? this.starts,
    ends: ends ?? this.ends,
    label: label ?? this.label,
    weekdays: weekdays ?? this.weekdays,
    sheetIndex: sheetIndex,
  );

  /// The same slot standing for row [index] of a sheet (null: for none).
  SlotDraft withSheetIndex(int? index) => SlotDraft(
    kind: kind,
    starts: starts,
    ends: ends,
    label: label,
    weekdays: weekdays,
    sheetIndex: index,
  );

  @override
  bool operator ==(Object other) =>
      other is SlotDraft &&
      other.kind == kind &&
      other.starts == starts &&
      other.ends == ends &&
      other.label == label &&
      other.sheetIndex == sheetIndex &&
      setEquals(other.weekdays, weekdays);

  @override
  int get hashCode => Object.hash(
    kind,
    starts,
    ends,
    label,
    sheetIndex,
    Object.hashAllUnordered(weekdays),
  );

  @override
  String toString() =>
      'SlotDraft(${kind.name} $label ${startMinutes ~/ 60}:${startMinutes % 60}'
      '–${endMinutes ~/ 60}:${endMinutes % 60} $weekdays)';
}

/// Whether [period] is a named slot: stored as a lesson, with a label.
bool isNamedPeriod(PeriodRecord period) =>
    !period.isBreak && (period.label?.trim().isNotEmpty ?? false);

/// Whether [period] is a counted lesson.
bool isLessonPeriod(PeriodRecord period) =>
    !period.isBreak && !isNamedPeriod(period);

int _byTime(SlotDraft a, SlotDraft b) {
  final start = a.startMinutes.compareTo(b.startMinutes);
  return start != 0 ? start : a.endMinutes.compareTo(b.endMinutes);
}

/// [slots] in the order of the day: by start, then by end; equal ones keep their order.
List<SlotDraft> sortSlots(Iterable<SlotDraft> slots) {
  final indexed = slots.indexed.toList()
    ..sort((a, b) {
      final time = _byTime(a.$2, b.$2);
      return time != 0 ? time : a.$1.compareTo(b.$1);
    });
  return [for (final e in indexed) e.$2];
}

/// [periods] in the order of the day, whatever their indexes are.
List<PeriodRecord> sortPeriods(Iterable<PeriodRecord> periods) {
  final indexed = periods.indexed.toList()
    ..sort((a, b) {
      final start = minutesOf(a.$2.starts).compareTo(minutesOf(b.$2.starts));
      if (start != 0) return start;
      final end = minutesOf(a.$2.ends).compareTo(minutesOf(b.$2.ends));
      return end != 0 ? end : a.$1.compareTo(b.$1);
    });
  return [for (final e in indexed) e.$2];
}

/// A slot of the input with the row it becomes.
@immutable
class NumberedSlot {
  const NumberedSlot({
    required this.position,
    required this.slot,
    required this.period,
  });

  /// Where [slot] stood in the list given to [numberSlotDrafts].
  final int position;
  final SlotDraft slot;
  final PeriodRecord period;
}

/// The rows [slots] become, in the order of the day:
///
/// - real lessons are numbered 1..n by start time;
/// - a named slot keeps the index it has in [existing] (same label, or same start) while
///   that index is free, else takes the highest free one (15, 14, …), in order of time;
/// - a break takes the number of the real lesson before it; before the first lesson, or
///   when that number is taken by another break, the next free one.
///
/// Validate with [validateSlots] first: a slot that does not fit (more than
/// [maxSlotIndex] of a kind) is left out here.
List<NumberedSlot> numberSlotDrafts(
  List<SlotDraft> slots, {
  required String schoolId,
  Iterable<PeriodRecord> existing = const [],
}) {
  final ordered = slots.indexed.toList()
    ..sort((a, b) {
      final time = _byTime(a.$2, b.$2);
      return time != 0 ? time : a.$1.compareTo(b.$1);
    });
  final index = <int, int>{}; // position -> index

  // Real lessons: the number a family reads.
  var lessons = 0;
  for (final (position, slot) in ordered) {
    if (!slot.isLesson) continue;
    if (lessons >= maxSlotIndex) break;
    index[position] = ++lessons;
  }

  // Named slots: an index of their own, kept when the school already has the slot.
  final taken = <int>{for (var i = 1; i <= lessons; i++) i};
  final old = [
    for (final p in existing)
      if (isNamedPeriod(p)) p,
  ];
  final named = [
    for (final e in ordered)
      if (e.$2.isNamed) e,
  ];
  String fold(String s) => s.trim().toLowerCase();
  for (final byLabel in [true, false]) {
    for (final (position, slot) in named) {
      if (index.containsKey(position)) continue;
      final match = old
          .where(
            (p) =>
                !taken.contains(p.index) &&
                (byLabel
                    ? fold(p.label!) == fold(slot.label)
                    : minutesOf(p.starts) == slot.startMinutes),
          )
          .firstOrNull;
      if (match == null) continue;
      index[position] = match.index;
      taken.add(match.index);
    }
  }
  for (final (position, _) in named) {
    if (index.containsKey(position)) continue;
    for (var i = maxSlotIndex; i >= 1; i--) {
      if (taken.add(i)) {
        index[position] = i;
        break;
      }
    }
  }

  // Breaks: the lesson before, at least 1 (the server's lower bound), unique among breaks.
  final breaks = <int>{};
  var before = 0;
  for (final (position, slot) in ordered) {
    if (slot.isLesson && index.containsKey(position)) before = index[position]!;
    if (!slot.isBreak) continue;
    var i = before < 1 ? 1 : before;
    while (i <= maxSlotIndex && breaks.contains(i)) {
      i++;
    }
    if (i > maxSlotIndex) {
      i = maxSlotIndex;
      while (i >= 1 && breaks.contains(i)) {
        i--;
      }
    }
    if (i < 1) continue;
    breaks.add(i);
    index[position] = i;
  }

  return [
    for (final (position, slot) in ordered)
      if (index[position] case final i?)
        NumberedSlot(
          position: position,
          slot: slot,
          period: PeriodRecord(
            schoolId: schoolId,
            index: i,
            label: slot.storedLabel,
            starts: slot.starts,
            ends: slot.ends,
            kind: slot.isBreak ? 'break' : 'lesson',
          ),
        ),
  ];
}

/// The rows [slots] become, by time: what `school_periods_set` takes. See
/// [numberSlotDrafts] for the rule.
List<PeriodRecord> numberSlots(
  List<SlotDraft> slots, {
  required String schoolId,
  Iterable<PeriodRecord> existing = const [],
}) => [
  for (final n in numberSlotDrafts(
    slots,
    schoolId: schoolId,
    existing: existing,
  ))
    n.period,
];

enum SlotIssueKind {
  /// The slot ends at or before its start.
  endNotAfterStart,

  /// Two slots share time. [SlotIssue.other] is the second one.
  overlap,

  /// More real lessons and named slots together, or more breaks, than [maxSlotIndex].
  tooMany,

  /// A named slot without a name.
  emptyLabel,

  /// A label of more than [maxSlotLabel] characters.
  labelTooLong,
}

@immutable
class SlotIssue {
  const SlotIssue(this.kind, {this.position, this.other});

  final SlotIssueKind kind;

  /// The slot's place in the list given to [validateSlots]; null for [SlotIssueKind.tooMany]
  /// of the whole list.
  final int? position;

  /// The other slot of an overlap.
  final int? other;

  @override
  bool operator ==(Object other) =>
      other is SlotIssue &&
      other.kind == kind &&
      other.position == position &&
      other.other == this.other;

  @override
  int get hashCode => Object.hash(kind, position, other);

  @override
  String toString() => 'SlotIssue(${kind.name}, $position, $other)';
}

/// What keeps [slots] from being saved; empty when they are fine. Slots that only touch
/// (one ends when the next starts) do not overlap, and neither do two named slots that
/// share no weekday (a shorter Wednesday has its own "Verabschiedung").
List<SlotIssue> validateSlots(List<SlotDraft> slots) {
  final issues = <SlotIssue>[];
  for (final (i, slot) in slots.indexed) {
    if (slot.endMinutes <= slot.startMinutes) {
      issues.add(SlotIssue(SlotIssueKind.endNotAfterStart, position: i));
    }
    if (slot.isNamed && slot.label.trim().isEmpty) {
      issues.add(SlotIssue(SlotIssueKind.emptyLabel, position: i));
    }
    if (!slot.isLesson && slot.label.trim().length > maxSlotLabel) {
      issues.add(SlotIssue(SlotIssueKind.labelTooLong, position: i));
    }
  }
  bool valid(SlotDraft s) => s.endMinutes > s.startMinutes;
  for (var i = 0; i < slots.length; i++) {
    for (var j = i + 1; j < slots.length; j++) {
      final a = slots[i];
      final b = slots[j];
      if (!valid(a) || !valid(b)) continue;
      if (a.startMinutes >= b.endMinutes || b.startMinutes >= a.endMinutes) {
        continue;
      }
      if (a.isNamed &&
          b.isNamed &&
          a.weekdays.intersection(b.weekdays).isEmpty) {
        continue;
      }
      issues.add(SlotIssue(SlotIssueKind.overlap, position: i, other: j));
    }
  }
  final indexed = slots.where((s) => !s.isBreak).length;
  final breaks = slots.where((s) => s.isBreak).length;
  if (indexed > maxSlotIndex || breaks > maxSlotIndex) {
    issues.add(const SlotIssue(SlotIssueKind.tooMany));
  }
  return issues;
}

/// [periods] (one school's) as editable slots, by time. A named slot's weekdays are the
/// days [lessons] (one timetable's) have a cell on its index; without [lessons] they are
/// [defaultSlotWeekdays].
List<SlotDraft> slotsFromPeriods(
  Iterable<PeriodRecord> periods, {
  Iterable<LessonRecord>? lessons,
}) => [
  for (final p in sortPeriods(periods))
    if (p.isBreak)
      SlotDraft.pause(starts: p.starts, ends: p.ends, label: p.label ?? '')
    else if (isNamedPeriod(p))
      SlotDraft.named(
        label: p.label!.trim(),
        starts: p.starts,
        ends: p.ends,
        weekdays: lessons == null
            ? defaultSlotWeekdays
            : {
                for (final l in lessons)
                  if (l.periodIndex == p.index && l.kind == 'lesson') l.weekday,
              },
      )
    else
      SlotDraft.lesson(starts: p.starts, ends: p.ends),
];

/// The slots of a school that has none yet: the template the server gives a new school
/// (`api.school_save`): six 45-minute lessons from 08:00, a 5-minute break after lessons
/// 1, 3 and 5, a 20-minute break after lessons 2 and 4.
List<SlotDraft> defaultSlots() {
  final out = <SlotDraft>[];
  var at = 8 * 60;
  for (var lesson = 1; lesson <= 6; lesson++) {
    out.add(SlotDraft.lesson(starts: _at(at), ends: _at(at + 45)));
    at += 45;
    if (lesson == 6) break;
    final pause = lesson.isEven ? 20 : 5;
    out.add(SlotDraft.pause(starts: _at(at), ends: _at(at + pause)));
    at += pause;
  }
  return out;
}

/// How long a new slot of [kind] is proposed to last, in minutes.
int defaultSlotMinutes(SlotKind kind) => switch (kind) {
  SlotKind.lesson => 45,
  SlotKind.pause => 20,
  SlotKind.named => 30,
};

/// A proposal for the next slot of [kind]: it starts where the last one of [slots] ends
/// (08:00 in an empty list) and lasts [defaultSlotMinutes]; never past midnight.
SlotDraft nextSlot(
  List<SlotDraft> slots,
  SlotKind kind, {
  String label = '',
  Set<int> weekdays = defaultSlotWeekdays,
}) {
  var start = 8 * 60;
  if (slots.isNotEmpty) {
    start = slots.map((s) => s.endMinutes).reduce((a, b) => a > b ? a : b);
  }
  if (start > 23 * 60 + 58) start = 23 * 60 + 58;
  return SlotDraft(
    kind: kind,
    starts: _at(start),
    ends: _at(start + defaultSlotMinutes(kind)),
    label: label,
    weekdays: weekdays,
  );
}

/// What replacing [before] with [after] does to lessons that sit on a period index.
@immutable
class PeriodChanges {
  const PeriodChanges({required this.moved, required this.gone});

  /// Old index → new index, for every old lesson-kind period that still exists at the
  /// same start time (identity included).
  final Map<int, int> moved;

  /// Old lesson-kind indexes with no period at their start time any more.
  final Set<int> gone;

  /// Old indexes that now mean something else or nothing: a lesson stored on one of them
  /// would show at another time, or not at all, unless it is rewritten.
  Set<int> get broken => {
    ...gone,
    for (final e in moved.entries)
      if (e.key != e.value) e.key,
  };

  bool get isEmpty => broken.isEmpty;

  /// The index a lesson on old [index] belongs on now; null when its time is gone. An
  /// index the school never had is kept as it is.
  int? indexFor(int index) {
    if (gone.contains(index)) return null;
    return moved[index] ?? index;
  }
}

/// Compares the lesson-kind periods (real lessons and named slots) of one school before
/// and after: a period is the same when it starts at the same minute.
PeriodChanges periodChanges(
  Iterable<PeriodRecord> before,
  Iterable<PeriodRecord> after,
) {
  final byStart = {
    for (final p in after)
      if (!p.isBreak) minutesOf(p.starts): p.index,
  };
  final moved = <int, int>{};
  final gone = <int>{};
  for (final p in before) {
    if (p.isBreak) continue;
    final now = byStart[minutesOf(p.starts)];
    if (now == null) {
      gone.add(p.index);
    } else {
      moved[p.index] = now;
    }
  }
  return PeriodChanges(moved: moved, gone: gone);
}

/// Whether two sets of periods are the same rows (kind, index, times, label), in any order.
bool samePeriods(Iterable<PeriodRecord> a, Iterable<PeriodRecord> b) {
  String key(PeriodRecord p) =>
      '${p.kind}:${p.index}:${minutesOf(p.starts)}:${minutesOf(p.ends)}:'
      '${p.label?.trim() ?? ''}';
  return setEquals({for (final p in a) key(p)}, {for (final p in b) key(p)});
}
