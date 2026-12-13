import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/features/school/domain/school_models.dart';
import 'package:wuselwall/features/school/domain/slots.dart';
import 'package:wuselwall/features/school/domain/timetable_import.dart';

import '../../support/fake_school.dart';

TimeOfDay t(int h, int m) => TimeOfDay(hour: h, minute: m);

/// A kindergarten sheet as the scan sends it with `slots`.
const _kindergarten = '''
{"format":"wuselwall-timetable/1",
 "periods":[{"index":1,"starts":"08:20","ends":"10:00"},{"index":2,"starts":"10:20","ends":"11:40"}],
 "slots":[
   {"index":15,"label":"Ankunft","starts":"08:00","ends":"08:20"},
   {"kind":"break","label":"Znüni","starts":"10:00","ends":"10:20","after":1},
   {"index":14,"label":"Verabschiedung","starts":"11:40","ends":"11:50","after":2}],
 "lessons":[
   {"day":1,"period":1,"subject":"Freispiel"},
   {"day":1,"period":2,"subject":"X"},
   {"day":2,"period":1,"subject":"x"},
   {"day":1,"period":15,"subject":"X","title":"Ankunft"},
   {"day":2,"period":15,"subject":"X","title":"Ankunft"},
   {"day":1,"period":14,"subject":"X","title":"Verabschiedung"},
   {"day":2,"period":14,"subject":"Singen"}]}
''';

String show(SlotDraft s) =>
    '${s.kind.name}:${s.label}@${s.starts.hour}:${s.starts.minute}-'
    '${s.ends.hour}:${s.ends.minute}#${s.sheetIndex}';

void main() {
  final data = referenceSchoolData();

  group('parse', () {
    test('reads slots and a lesson title, and writes them again', () {
      final import = parseTimetableImport(_kindergarten);
      expect(import.periods.map((p) => p.index), [1, 2]);
      expect(import.slots.map((s) => s.label), [
        'Ankunft',
        'Znüni',
        'Verabschiedung',
      ]);
      expect(import.slots.map((s) => s.index), [15, null, 14]);
      expect(import.slots.map((s) => s.isBreak), [false, true, false]);
      expect(import.slots.map((s) => s.after), [null, 1, 2]);
      expect(import.slots.first.starts, t(8, 0));
      expect(import.lessons[3].title, 'Ankunft');
      expect(import.lessons[3].isSlotMark, isTrue);
      expect(import.lessons[6].isSlotMark, isFalse);
      expect(import.lessons[0].title, isNull);

      final again = parseTimetableImportJson(import.toJson());
      expect(again.slots.map((s) => '${s.index}${s.label}${s.after}'), [
        'nullAnkunftnull'.replaceFirst('null', '15'),
        'nullZnüni1',
        '14Verabschiedung2',
      ]);
      expect(again.lessons[3].title, 'Ankunft');
    });

    test('is tolerant about slots: no times, a start alone, no label', () {
      final import = parseTimetableImport('''
{"slots":[{"index":15,"label":"Ankunft"},
          {"kind":"break","label":"Pause","starts":"10:00","after":1},
          {"index":14,"starts":"11:00","ends":"11:10"},
          {"index":13,"label":"Abschied","starts":"12:00","ends":"11:00"},
          "nonsense"],
 "lessons":[{"day":1,"period":1,"subject":"Ma"}]}''');
      expect(import.slots.map((s) => s.label), [
        'Ankunft',
        'Pause',
        'Abschied',
      ]);
      expect(import.slots[0].starts, isNull);
      expect(import.slots[1].starts, t(10, 0));
      expect(import.slots[1].ends, isNull);
      expect(import.slots[2].ends, isNull, reason: 'an end before the start');
    });

    test('a title without a subject is still the subject', () {
      final import = parseTimetableImport(
        '{"lessons":[{"day":1,"period":1,"title":"Hort"}]}',
      );
      expect(import.lessons.single.subject, 'Hort');
      expect(import.lessons.single.title, isNull);
    });

    test('more than fifteen slots are too many', () {
      final slots = [
        for (var i = 0; i < 16; i++) '{"label":"S$i","kind":"break"}',
      ].join(',');
      expect(
        () => parseTimetableImport(
          '{"slots":[$slots],"lessons":[{"day":1,"period":1,"subject":"Ma"}]}',
        ),
        throwsA(
          isA<ImportParseException>().having(
            (e) => e.error,
            'error',
            ImportError.tooMany,
          ),
        ),
      );
    });
  });

  group('slotsForImport', () {
    test('a new school: periods and slots as one list by time', () {
      final import = parseTimetableImport(_kindergarten);
      final slots = slotsForImport(import);
      expect(slots.map(show), [
        'named:Ankunft@8:0-8:20#15',
        'lesson:@8:20-10:0#1',
        'pause:Znüni@10:0-10:20#null',
        'lesson:@10:20-11:40#2',
        'named:Verabschiedung@11:40-11:50#14',
      ]);
      // The days the sheet marks; a cell with real text is a lesson, no mark.
      expect(slots.first.weekdays, {1, 2});
      expect(slots.last.weekdays, {1});
      expect(validateSlots(slots), isEmpty);
    });

    test('rows without times are placed by `after`', () {
      final import = parseTimetableImport(
        '''
{"periods":[{"index":1,"starts":"08:20","ends":"10:00"},{"index":2,"starts":"10:30","ends":"11:40"}],
 "slots":[{"index":15,"label":"Ankunft"},
          {"kind":"break","label":"Znüni","after":1},
          {"index":14,"label":"Garderobe","after":1},
          {"index":13,"label":"Verabschiedung","starts":"11:40","after":2},
          {"index":12,"label":"Mittagstisch","after":13}],
 "lessons":[{"day":1,"period":1,"subject":"Freispiel"},{"day":3,"period":2,"subject":"Turnen"}]}''',
      );
      final slots = slotsForImport(import);
      expect(slots.map(show), [
        'named:Ankunft@7:50-8:20#15',
        'lesson:@8:20-10:0#1',
        'pause:Znüni@10:0-10:20#null',
        // Thirty minutes would run into the second lesson: it ends where that starts.
        'named:Garderobe@10:20-10:30#14',
        'lesson:@10:30-11:40#2',
        'named:Verabschiedung@11:40-12:10#13',
        'named:Mittagstisch@12:10-12:40#12',
      ]);
      // No mark anywhere: every day of the sheet.
      expect(slots.first.weekdays, {1, 3});
      expect(validateSlots(slots), isEmpty);
    });

    test('no times at all: the starter template, extended', () {
      final import = parseTimetableImport(
        '{"grid":{"Mo":["Ma","D",null,null,null,null,"Sp"]}}',
      );
      final slots = slotsForImport(import);
      final lessons = slots.where((s) => s.isLesson).toList();
      expect(lessons.map((s) => s.sheetIndex), [1, 2, 3, 4, 5, 6, 7]);
      expect(lessons.first.starts, t(8, 0));
      expect(lessons[5].ends, t(13, 25));
      expect([lessons[6].starts, lessons[6].ends], [t(13, 30), t(14, 15)]);
      expect(slots.where((s) => s.isBreak), hasLength(6));
      expect(validateSlots(slots), isEmpty);
    });

    test('an existing school keeps its times and gains the named slots', () {
      final import = parseTimetableImport(_kindergarten);
      final slots = slotsForImport(import, existing: data.periods);
      final lessons = slots.where((s) => s.isLesson).toList();
      expect(lessons.map((s) => s.starts), [t(8, 0), t(8, 50), t(9, 55)]);
      expect(lessons.map((s) => s.sheetIndex), [1, 2, null]);
      expect(slots.where((s) => s.isNamed).map((s) => s.label), [
        'Ankunft',
        'Verabschiedung',
      ]);
      // The sheet's break is not added: the school has its own.
      expect(slots.where((s) => s.label == 'Znüni'), isEmpty);
    });
  });

  group('resolveImport with slots', () {
    test(
      'marks are the named slot\'s days, never a subject or a 15th lesson',
      () {
        final import = parseTimetableImport(_kindergarten);
        final slots = slotsForImport(import);
        final resolved = resolveImport(
          import,
          subjects: data.subjects,
          periods: const [],
          schoolId: 'new',
          slots: slots,
          decisions: const {},
        );
        expect(
          resolved.periods!.map((p) => '${p.kind}:${p.index}:${p.label}'),
          [
            'lesson:15:Ankunft',
            'lesson:1:null',
            'break:1:Znüni',
            'lesson:2:null',
            'lesson:14:Verabschiedung',
          ],
        );
        // "X" in a lesson row is one generic subject; "Singen" in the named row a lesson.
        expect(resolved.newSubjects.map((s) => '${s.word}:${s.isGeneric}'), [
          'Freispiel:false',
          'X:true',
          'Singen:false',
        ]);
        String cell(ResolvedLesson l) =>
            '${l.weekday}/${l.period}:${l.title ?? l.newSubjectKey}';
        expect(resolved.lessons.map(cell), [
          '1/1:freispiel',
          '1/2:x',
          '2/1:x',
          '2/14:singen',
          '1/15:Ankunft',
          '2/15:Ankunft',
          '1/14:Verabschiedung',
        ]);
        expect(resolved.lessons.where((l) => l.isNamedSlot), hasLength(3));
        expect(resolved.lessonCount, 4);
        expect(resolved.warnings, isEmpty);
      },
    );

    test(
      'lessons follow their slot through an edit; a removed slot drops them',
      () {
        final import = parseTimetableImport(_kindergarten);
        var slots = slotsForImport(import);
        // The first lesson starts later, Ankunft now on three days, Verabschiedung gone.
        slots = [
          for (final s in slots)
            if (s.sheetIndex == 1)
              s.copyWith(starts: t(8, 30))
            else if (s.label == 'Ankunft')
              s.copyWith(weekdays: {1, 2, 3}, ends: t(8, 30))
            else if (s.label != 'Verabschiedung')
              s,
        ];
        final resolved = resolveImport(
          import,
          subjects: data.subjects,
          periods: const [],
          schoolId: 'new',
          slots: slots,
        );
        expect(
          resolved.lessons.where((l) => l.period == 1).map((l) => l.weekday),
          [1, 2],
        );
        expect(
          resolved.lessons.where((l) => l.isNamedSlot).map((l) => l.weekday),
          [1, 2, 3],
        );
        // "Singen" stood in the removed slot: dropped, and said. Its mark needs no word.
        expect(resolved.warnings.single.kind, ImportWarningKind.unmatchedTimes);
        expect(resolved.warnings.single.count, 1);
      },
    );

    test('a lesson by clock time finds its slot, also a named one', () {
      final import = parseTimetableImport('''
{"slots":[{"label":"Ankunft","starts":"08:00","ends":"08:20"}],
 "periods":[{"index":1,"starts":"08:20","ends":"10:00"}],
 "lessons":[{"day":1,"starts":"08:22","subject":"Ma"},
            {"day":2,"starts":"08:00","subject":"X","title":"Ankunft"},
            {"day":3,"starts":"15:00","subject":"Ma"}]}''');
      final slots = slotsForImport(import);
      expect(slots.first.weekdays, {2});
      final resolved = resolveImport(
        import,
        subjects: data.subjects,
        periods: const [],
        schoolId: 'new',
        slots: slots,
      );
      expect(resolved.lessons.map((l) => '${l.weekday}/${l.period}'), [
        '1/1',
        '2/15',
      ]);
      expect(resolved.warnings.single.count, 1);
    });

    test('unchanged slots of an existing school are not written', () {
      final import = parseTimetableImport(
        '{"lessons":[{"day":1,"period":1,"subject":"Ma"}]}',
      );
      final resolved = resolveImport(
        import,
        subjects: data.subjects,
        periods: data.periods,
        schoolId: 'school-1',
        slots: slotsForImport(import, existing: data.periods),
      );
      expect(resolved.periods, isNull);
      expect(resolved.lessons.single.subjectId, 'sub-ma');
    });
  });

  group('resolveImport without slots (the old preview)', () {
    test('a named row never extends the bell times and makes no subject X', () {
      final import = parseTimetableImport(_kindergarten);
      final resolved = resolveImport(
        import,
        subjects: data.subjects,
        periods: data.periods,
        schoolId: 'school-1',
      );
      expect(resolved.periods, isNull);
      expect(resolved.lessons.map((l) => l.period), [1, 2, 1]);
      expect(resolved.newSubjects.map((s) => s.word), ['Freispiel', 'X']);
      // "Singen" in the named row has no place here.
      expect(
        resolved.warnings
            .where((w) => w.kind == ImportWarningKind.unmatchedTimes)
            .single
            .count,
        1,
      );
    });

    test('extending stops below a named slot the school has', () {
      final periods = numberSlots([
        SlotDraft.lesson(starts: t(8, 0), ends: t(8, 45)),
        SlotDraft.named(label: 'Ankunft', starts: t(7, 30), ends: t(8, 0)),
      ], schoolId: 's');
      final extended = extendPeriods(periods, schoolId: 's', upTo: 3);
      expect(extended.where(isLessonPeriod).map((p) => p.index), [1, 2, 3]);
      expect(extended.where(isNamedPeriod).single.index, 15);
      expect(extended.where((p) => p.isBreak).map((p) => p.index), [1, 2]);
    });
  });

  group('subject decisions', () {
    final import = parseTimetableImport('''
{"lessons":[{"day":1,"period":1,"subject":"X"},
            {"day":1,"period":2,"subject":"Wk","name":"Werken"},
            {"day":1,"period":3,"subject":"HSU","like":"Ma"},
            {"day":2,"period":1,"subject":"Rel"},
            {"day":2,"period":2,"subject":"Ma"}]}''');
    ResolvedImport resolve(Map<String, SubjectDecision>? decisions) =>
        resolveImport(
          import,
          subjects: data.subjects,
          periods: data.periods,
          schoolId: 'school-1',
          decisions: decisions,
        );

    test('flags the mark as generic; untouched without decisions', () {
      final resolved = resolve(null);
      expect(resolved.newSubjects.map((s) => s.isGeneric), [
        true,
        false,
        false,
        false,
      ]);
      expect(resolved.newSubjects[2].suggestedId, 'sub-ma');
      expect(resolved.newSubjects[2].mapToSubjectId, isNull);
      expect(resolved.lessons, hasLength(5));
      for (final mark in ['X', 'x', '×', '✗', '✓', '•']) {
        expect(isGenericSubjectMark(mark), isTrue, reason: mark);
      }
      expect(isGenericSubjectMark('Ma'), isFalse);
    });

    test('rename, look, skip, map to an existing subject', () {
      final resolved = resolve({
        'x': const SubjectDecision(
          shortName: 'U',
          name: 'Unterricht',
          tint: 'mint',
          iconKey: 'book',
        ),
        'wk': const SubjectDecision.skipped(),
        'rel': const SubjectDecision.mapTo('sub-d'),
      });
      final x = resolved.newSubjects[0];
      expect(
        [x.shortName, x.name, x.tint, x.iconKey, x.word],
        ['U', 'Unterricht', 'mint', 'book', 'X'],
      );
      expect(x.willCreate, isTrue);
      expect(resolved.newSubjects[1].skip, isTrue);
      // No decision: the scan's suggestion is taken.
      expect(resolved.newSubjects[2].mapToSubjectId, 'sub-ma');
      expect(resolved.newSubjects[3].mapToSubjectId, 'sub-d');
      expect(
        resolved.lessons.map(
          (l) => '${l.weekday}/${l.period}:${l.subjectId ?? l.newSubjectKey}',
        ),
        ['1/1:x', '1/3:sub-ma', '2/1:sub-d', '2/2:sub-ma'],
      );
      // Twice is once.
      final again = applySubjectDecisions(resolved, const {});
      expect(again.lessons, hasLength(4));
      expect(again.newSubjects[0].name, 'Unterricht');
      expect(again.newSubjects[1].skip, isTrue);
    });

    test(
      'a decision without a target creates the subject despite a suggestion',
      () {
        final resolved = resolve({'hsu': const SubjectDecision()});
        expect(resolved.newSubjects[2].willCreate, isTrue);
        expect(resolved.lessons[2].newSubjectKey, 'hsu');
        // Blank edits and an unknown tint keep what the sheet had.
        final blank = resolve({
          'wk': const SubjectDecision(shortName: ' ', name: '', tint: 'neon'),
        });
        expect(blank.newSubjects[1].shortName, 'Wk');
        expect(blank.newSubjects[1].name, 'Werken');
        expect(blank.newSubjects[1].tint, isNull);
      },
    );
  });

  test('findSubject: short name, then name, then alias', () {
    const subjects = [
      SubjectRecord(id: 'a', name: 'Sport', shortName: 'Sp', tint: 'blue'),
      SubjectRecord(
        id: 'b',
        name: 'Sp',
        shortName: 'X1',
        tint: 'blue',
        aliases: ['Turnen'],
      ),
    ];
    expect(findSubject(subjects, 'sp')?.id, 'a');
    expect(findSubject(subjects, 'turnen')?.id, 'b');
    expect(findSubject(subjects, 'Musik'), isNull);
    expect(findSubject(subjects, null), isNull);
  });
}
