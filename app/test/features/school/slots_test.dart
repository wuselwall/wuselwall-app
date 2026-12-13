import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/features/school/domain/school_models.dart';
import 'package:wuselwall/features/school/domain/slots.dart';

TimeOfDay t(int h, int m) => TimeOfDay(hour: h, minute: m);

SlotDraft lesson(int h, int m, int h2, int m2) =>
    SlotDraft.lesson(starts: t(h, m), ends: t(h2, m2));
SlotDraft pause(int h, int m, int h2, int m2) =>
    SlotDraft.pause(starts: t(h, m), ends: t(h2, m2));
SlotDraft named(
  String label,
  int h,
  int m,
  int h2,
  int m2, {
  Set<int> days = defaultSlotWeekdays,
}) => SlotDraft.named(
  label: label,
  starts: t(h, m),
  ends: t(h2, m2),
  weekdays: days,
);

String row(PeriodRecord p) =>
    '${p.kind}:${p.index}:${p.label ?? '-'}@${p.starts.hour}:${p.starts.minute}';

void main() {
  group('numberSlots', () {
    test('real lessons count by time, named slots take 15 downward', () {
      final periods = numberSlots([
        named('Verabschiedung', 11, 40, 11, 50),
        lesson(10, 20, 11, 40),
        named('Ankunft', 8, 0, 8, 20),
        lesson(8, 20, 10, 0),
        pause(10, 0, 10, 20),
      ], schoolId: 's');
      expect(periods.map(row), [
        'lesson:15:Ankunft@8:0',
        'lesson:1:-@8:20',
        'break:1:-@10:0',
        'lesson:2:-@10:20',
        'lesson:14:Verabschiedung@11:40',
      ]);
      expect(periods.every((p) => p.schoolId == 's'), isTrue);
    });

    test(
      'a break before the first lesson takes 1, the next one the next free',
      () {
        final periods = numberSlots([
          pause(7, 45, 8, 0),
          lesson(8, 0, 8, 45),
          pause(8, 45, 8, 50),
          lesson(8, 50, 9, 35),
          pause(9, 35, 9, 55),
        ], schoolId: 's');
        expect(periods.where((p) => p.isBreak).map((p) => p.index), [1, 2, 3]);
        expect(periods.where((p) => !p.isBreak).map((p) => p.index), [1, 2]);
        // Unique per kind, never below 1: what `school_periods_set` asks for.
        final keys = periods.map((p) => '${p.kind}:${p.index}').toSet();
        expect(keys, hasLength(periods.length));
        expect(periods.every((p) => p.index >= 1 && p.index <= 15), isTrue);
      },
    );

    test('the server template numbers as the server seeds it', () {
      final periods = numberSlots(defaultSlots(), schoolId: 's');
      expect(periods.map((p) => '${p.kind}:${p.index}'), [
        'lesson:1',
        'break:1',
        'lesson:2',
        'break:2',
        'lesson:3',
        'break:3',
        'lesson:4',
        'break:4',
        'lesson:5',
        'break:5',
        'lesson:6',
      ]);
      expect(periods.first.starts, t(8, 0));
      expect(periods[3].ends, t(9, 55));
      expect(periods.last.ends, t(13, 25));
    });

    test('a named slot the school has keeps its index', () {
      final existing = numberSlots([
        named('Ankunft', 8, 0, 8, 20),
        lesson(8, 20, 10, 0),
        named('Verabschiedung', 11, 40, 11, 50),
      ], schoolId: 's');
      expect(existing.map((p) => p.index), [15, 1, 14]);
      // Ankunft goes, a new slot comes: Verabschiedung stays on 14.
      final periods = numberSlots(
        [
          lesson(8, 20, 10, 0),
          named('Mittagstisch', 12, 0, 13, 0),
          named('Verabschiedung', 11, 45, 11, 55),
        ],
        schoolId: 's',
        existing: existing,
      );
      expect(periods.map(row), [
        'lesson:1:-@8:20',
        'lesson:14:Verabschiedung@11:45',
        'lesson:15:Mittagstisch@12:0',
      ]);
    });

    test('what does not fit is left out', () {
      final slots = [
        for (var i = 0; i < 14; i++) lesson(6 + i, 0, 6 + i, 45),
        named('A', 5, 0, 5, 30),
        named('B', 21, 0, 21, 30),
      ];
      expect(
        validateSlots(slots).map((i) => i.kind),
        contains(SlotIssueKind.tooMany),
      );
      final periods = numberSlots(slots, schoolId: 's');
      expect(periods, hasLength(15));
      expect(periods.map((p) => p.index).toSet(), hasLength(15));
    });
  });

  group('validateSlots', () {
    test('a clean day has no issue; touching slots do not overlap', () {
      expect(validateSlots(defaultSlots()), isEmpty);
    });

    test('names each problem with its position', () {
      final issues = validateSlots([
        lesson(8, 0, 8, 45),
        lesson(8, 30, 9, 15),
        pause(10, 0, 10, 0),
        named('  ', 11, 0, 11, 30),
        named('x' * 41, 12, 0, 12, 30),
      ]);
      expect(issues, [
        const SlotIssue(SlotIssueKind.endNotAfterStart, position: 2),
        const SlotIssue(SlotIssueKind.emptyLabel, position: 3),
        const SlotIssue(SlotIssueKind.labelTooLong, position: 4),
        const SlotIssue(SlotIssueKind.overlap, position: 0, other: 1),
      ]);
    });

    test('named slots on different days may share a time', () {
      expect(
        validateSlots([
          named('Verabschiedung', 11, 40, 11, 50, days: {1, 2, 4, 5}),
          named('Verabschiedung', 11, 30, 11, 45, days: {3}),
        ]),
        isEmpty,
      );
      expect(
        validateSlots([
          named('Verabschiedung', 11, 40, 11, 50, days: {1, 3}),
          named('Verabschiedung', 11, 30, 11, 45, days: {3}),
        ]).single.kind,
        SlotIssueKind.overlap,
      );
    });

    test('more than fifteen breaks are too many as well', () {
      final issues = validateSlots([
        for (var i = 0; i < 16; i++) pause(6 + i, 0, 6 + i, 10),
      ]);
      expect(issues.single.kind, SlotIssueKind.tooMany);
    });
  });

  group('conversions', () {
    test('sorts by time, never by index', () {
      final periods = numberSlots([
        named('Ankunft', 8, 0, 8, 20),
        lesson(8, 20, 10, 0),
      ], schoolId: 's');
      final shuffled = periods.reversed.toList();
      expect(sortPeriods(shuffled).map((p) => p.index), [15, 1]);
      expect(
        sortSlots([lesson(9, 0, 9, 45), lesson(8, 0, 8, 45)]).first.starts,
        t(8, 0),
      );
    });

    test('periods become slots, a named slot with the days it has cells', () {
      final periods = numberSlots([
        named('Ankunft', 8, 0, 8, 20),
        lesson(8, 20, 10, 0),
        pause(10, 0, 10, 20),
      ], schoolId: 's');
      final slots = slotsFromPeriods(
        periods,
        lessons: const [
          LessonRecord(
            id: 'a',
            timetableId: 't',
            weekday: 1,
            periodIndex: 15,
            title: 'Ankunft',
          ),
          LessonRecord(
            id: 'b',
            timetableId: 't',
            weekday: 3,
            periodIndex: 15,
            title: 'Ankunft',
          ),
          LessonRecord(
            id: 'c',
            timetableId: 't',
            weekday: 2,
            periodIndex: 1,
            subjectId: 'sub',
          ),
        ],
      );
      expect(slots.map((s) => s.kind), [
        SlotKind.named,
        SlotKind.lesson,
        SlotKind.pause,
      ]);
      expect(slots.first.label, 'Ankunft');
      expect(slots.first.weekdays, {1, 3});
      expect(slotsFromPeriods(periods).first.weekdays, defaultSlotWeekdays);
      // And back again: the same rows.
      expect(
        samePeriods(
          numberSlots(slots, schoolId: 's', existing: periods),
          periods,
        ),
        isTrue,
      );
    });

    test('the next slot starts where the last ends', () {
      expect(nextSlot(const [], SlotKind.lesson).starts, t(8, 0));
      final slots = [lesson(8, 0, 8, 45), lesson(8, 50, 9, 35)];
      final l = nextSlot(slots, SlotKind.lesson);
      expect([l.starts, l.ends], [t(9, 35), t(10, 20)]);
      final b = nextSlot(slots, SlotKind.pause);
      expect([b.starts, b.ends], [t(9, 35), t(9, 55)]);
      final n = nextSlot(slots, SlotKind.named, label: 'Verabschiedung');
      expect(
        [n.starts, n.ends, n.label],
        [t(9, 35), t(10, 5), 'Verabschiedung'],
      );
      final late = nextSlot([lesson(23, 0, 23, 50)], SlotKind.lesson);
      expect(late.ends, t(23, 59));
      expect(validateSlots([late]), isEmpty);
    });

    test('period changes: what moved, what is gone', () {
      final before = numberSlots([
        lesson(8, 0, 8, 45),
        lesson(8, 50, 9, 35),
        lesson(9, 55, 10, 40),
      ], schoolId: 's');
      final after = numberSlots([
        lesson(7, 10, 7, 55),
        lesson(8, 0, 8, 45),
        lesson(9, 55, 10, 40),
      ], schoolId: 's');
      final changes = periodChanges(before, after);
      expect(changes.moved, {1: 2, 3: 3});
      expect(changes.gone, {2});
      expect(changes.broken, {1, 2});
      expect(changes.indexFor(1), 2);
      expect(changes.indexFor(2), isNull);
      expect(periodChanges(before, before).isEmpty, isTrue);
    });
  });
}
