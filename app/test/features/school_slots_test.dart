import 'package:flutter/cupertino.dart' show CupertinoPicker;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/app.dart' show localizationsDelegates;
import 'package:wuselwall/app/theme/app_theme.dart';
import 'package:wuselwall/app/theme/palette.dart';
import 'package:wuselwall/app/theme/ui_register.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/school/domain/school_models.dart';
import 'package:wuselwall/features/school/ui/school_week_grid.dart';

import '../support/fake_school.dart';
import '../support/fakes.dart';

/// Issue #388: slots are shown in the order of the day, never by index or by the order
/// they arrived in, and a named slot ("Ankunft") shows its name, not a lesson number.

final de = lookupAppLocalizations(const Locale('de'));

const _school = 'school-1';

PeriodRecord _period(
  int index,
  String starts,
  String ends, {
  String kind = 'lesson',
  String? label,
}) => PeriodRecord.fromJson({
  'id': 'p-$kind-$index',
  'school_id': _school,
  'index': index,
  'label': label,
  'starts_at': starts,
  'ends_at': ends,
  'kind': kind,
});

/// The reference school with other bell times.
SchoolData _with(List<PeriodRecord> periods, {List<LessonRecord>? lessons}) {
  final d = referenceSchoolData();
  return SchoolData(
    schools: d.schools,
    periods: periods,
    terms: d.terms,
    subjects: d.subjects,
    timetables: d.timetables,
    lessons: lessons ?? d.lessons,
    exceptions: d.exceptions,
    holidays: d.holidays,
  );
}

/// The reference bell times stored upside down, and arriving latest first: the lesson
/// numbered 3 is the earliest. The timetable's cells sit where the family sees them:
/// Mathe at 08:00 is stored on number 3.
SchoolData _upsideDown() {
  final d = referenceSchoolData();
  return _with(
    [
      _period(1, '09:55', '10:40'),
      _period(2, '09:35', '09:55', kind: 'break'),
      _period(2, '08:50', '09:35'),
      _period(1, '08:45', '08:50', kind: 'break'),
      _period(3, '08:00', '08:45'),
    ],
    lessons: [
      for (final l in d.lessons)
        if (l.periodIndex case final i?) l.onPeriod(4 - i) else l,
    ],
  );
}

Future<void> _openSchedule(WidgetTester t) async {
  await t.tap(
    find.descendant(
      of: homeNavigation(),
      matching: find.byIcon(Icons.school_outlined),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _pump(WidgetTester t, FakeSchoolRepository school) => pumpApp(
  t,
  overrides: baseOverrides(identity: FakeIdentityRepository(current: device())),
  school: school,
);

int _minutes(PeriodRecord p) => p.starts.hour * 60 + p.starts.minute;

void main() {
  group('the order of the day', () {
    test('periodsByTime sorts by start, a lesson before a break', () {
      final sorted = periodsByTime([
        _period(1, '09:55', '10:40'),
        _period(1, '08:00', '08:45', kind: 'break'),
        _period(3, '08:00', '08:45'),
        PeriodRecord.fromJson({
          'school_id': 'other',
          'index': 1,
          'starts_at': '07:00',
          'ends_at': '07:45',
          'kind': 'lesson',
        }),
      ], schoolId: _school);
      expect(
        [for (final p in sorted) '${p.kind} ${p.index}'],
        ['lesson 3', 'break 1', 'lesson 1'],
      );
    });

    test('a lesson slot with a label is a named slot, a break never', () {
      expect(_period(15, '07:45', '08:00', label: 'Ankunft').isNamed, isTrue);
      expect(_period(15, '07:45', '08:00', label: ' Ankunft ').name, 'Ankunft');
      expect(_period(1, '08:00', '08:45').isNamed, isFalse);
      expect(_period(1, '08:00', '08:45', label: '  ').isNamed, isFalse);
      expect(
        _period(1, '08:45', '09:05', kind: 'break', label: 'Znüni').isNamed,
        isFalse,
      );
    });

    test('renumbered lessons follow their slot and keep their time', () {
      LessonRecord on(int? period, {String id = 'l'}) => LessonRecord(
        id: id,
        timetableId: 'tt',
        weekday: 1,
        periodIndex: period,
        subjectId: 'sub-ma',
        room: 'R1',
        startsAt: period == null ? const TimeOfDay(hour: 13, minute: 0) : null,
        endsAt: period == null ? const TimeOfDay(hour: 15, minute: 0) : null,
      );
      // Nothing moves: nothing to write.
      expect(renumberLessons([on(1), on(2)], {1: 1, 2: 2}), isNull);
      // 3 and 1 change places, 2 stays; the care row has no slot.
      final swapped = renumberLessons(
        [on(3), on(2), on(1), on(null)],
        {3: 1, 2: 2, 1: 3},
      )!;
      expect(swapped.map((l) => l.periodIndex), [1, 2, 3, null]);
      expect(swapped.first.room, 'R1');
      // Slot 2 is gone and slot 3 moved onto its number: the lesson of the slot that
      // is gone would sit in the other's cell, so it is left out.
      final closed = renumberLessons(
        [on(1), on(2, id: 'gone'), on(3)],
        {1: 1, 3: 2},
      )!;
      expect(closed.map((l) => '${l.id}${l.periodIndex}'), ['l1', 'l2']);
      // A lesson of a slot that is gone keeps its number while nothing takes it.
      expect(renumberLessons([on(1), on(7)], {1: 1}), isNull);
    });

    testWidgets('the week grid lists slots by time and names a named slot', (
      t,
    ) async {
      SchoolPeriod p(int index, String s, String e, {String? label}) =>
          SchoolPeriod(
            index: index,
            label: label,
            starts: parseTime(s),
            ends: parseTime(e),
            kind: PeriodKind.lesson,
          );
      final monday = DateTime(2026, 9, 7);
      await t.pumpWidget(
        MaterialApp(
          locale: const Locale('de'),
          supportedLocales: const [Locale('de')],
          localizationsDelegates: localizationsDelegates,
          theme: AppTheme.build(UiRegister.adult, Shade.light),
          home: Scaffold(
            body: SizedBox(
              width: 900,
              child: SchoolWeekGrid(
                // Latest first, as a server without an order might send them.
                timetable: BoardTimetable(
                  memberId: 'kid',
                  periods: [
                    p(2, '08:50', '09:35'),
                    p(1, '08:00', '08:45'),
                    p(15, '07:45', '08:00', label: 'Ankunft'),
                  ],
                ),
                dates: [
                  for (var i = 0; i < 5; i++) monday.add(Duration(days: i)),
                ],
                days: [
                  SchoolDay(
                    memberId: 'kid',
                    lessons: [
                      Lesson.fromJson(const {
                        'period': 15,
                        'starts': '07:45',
                        'ends': '08:00',
                        'subject': 'Ankunft',
                        'kind': 'lesson',
                        'status': 'normal',
                        'notable': false,
                      }),
                    ],
                  ),
                  null,
                  null,
                  null,
                  null,
                ],
                labelWidth: 120,
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text(de.boardPeriod(15)), findsNothing);
      // The row's label and the cell in it.
      expect(find.text('Ankunft'), findsNWidgets(2));
      double top(String text) => t.getTopLeft(find.text(text).first).dy;
      expect(top('Ankunft'), lessThan(top(de.boardPeriod(1))));
      expect(top(de.boardPeriod(1)), lessThan(top(de.boardPeriod(2))));
    });
  });

  group('bell times', () {
    testWidgets(
      'slots stored upside down show by time, and Save puts the numbers right',
      (t) async {
        final school = FakeSchoolRepository(data: _upsideDown());
        await _pump(t, school);
        await _openSchedule(t);
        await t.tap(find.byTooltip(de.schoolEditSchool));
        await t.pumpAndSettle();

        // Top to bottom: 1. Stunde at 8:00, a break, 2. Stunde, a break, 3. Stunde.
        String label(int row) =>
            t.widget<Text>(find.byKey(ValueKey('bell-label-$row'))).data!;
        String start(int row) => t
            .widget<Text>(
              find.descendant(
                of: find.byKey(ValueKey('bell-start-$row')),
                matching: find.byType(Text),
              ),
            )
            .data!;
        expect(
          [for (var i = 0; i < 5; i++) label(i)],
          [
            de.boardPeriod(1),
            de.boardBreak,
            de.boardPeriod(2),
            de.boardBreak,
            de.boardPeriod(3),
          ],
        );
        expect(start(0), contains('8:00'));
        expect(start(4), contains('9:55'));

        // The stored numbers do not follow the times: Save is there to put them right.
        final save = find.descendant(
          of: find.byType(AppBar),
          matching: find.text(de.save),
        );
        expect(save, findsOneWidget);
        await t.tap(save);
        await t.pumpAndSettle();

        final periods = school.periodSets.single;
        expect(periods.map(_minutes), [480, 525, 530, 575, 595]);
        expect(periods.map((p) => p.index), [1, 1, 2, 2, 3]);
        expect(periods.map((p) => p.isBreak), [
          false,
          true,
          false,
          true,
          false,
        ]);

        // Every lesson follows its slot, so it keeps its time: Mathe was stored on
        // number 3 (08:00) and is on number 1 now.
        final sent = school.lessonSets.single;
        expect(sent.timetableId, 'tt-kid');
        expect(sent.lessons, hasLength(15));
        for (final l in sent.lessons) {
          expect(l.periodIndex, switch (l.subjectId) {
            'sub-ma' => 1,
            'sub-d' => 2,
            _ => 3,
          }, reason: '${l.subjectId} on day ${l.weekday}');
        }
        expect(find.text(de.save), findsNothing);
      },
    );

    testWidgets('a slot moved to an earlier time moves up, with its lessons', (
      t,
    ) async {
      final school = FakeSchoolRepository();
      await _pump(t, school);
      await _openSchedule(t);
      await t.tap(find.byTooltip(de.schoolEditSchool));
      await t.pumpAndSettle();

      // The third lesson (09:55) now starts at 06:55.
      final start = find.byKey(const ValueKey('bell-start-4'));
      await t.ensureVisible(start);
      await t.tap(start);
      await t.pumpAndSettle();
      const hour = ValueKey('time-wheel-hour');
      final row = t
          .widget<CupertinoPicker>(
            find.descendant(
              of: find.byKey(hour),
              matching: find.byType(CupertinoPicker),
            ),
          )
          .itemExtent;
      await t.drag(find.byKey(hour), Offset(0, row * 3));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('time-wheel-done')));
      await t.pumpAndSettle();

      // It is the first row now, and the first lesson of the day.
      expect(
        t.widget<Text>(find.byKey(const ValueKey('bell-label-0'))).data,
        de.boardPeriod(1),
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('bell-start-0')),
          matching: find.textContaining('6:55'),
        ),
        findsOneWidget,
      );
      await t.tap(
        find.descendant(of: find.byType(AppBar), matching: find.text(de.save)),
      );
      await t.pumpAndSettle();

      final periods = school.periodSets.single;
      expect(periods.map(_minutes), [415, 480, 525, 530, 575]);
      expect(periods.where((p) => !p.isBreak).map((p) => p.index), [1, 2, 3]);
      // Sport sat in the slot that moved and is the day's first lesson now.
      for (final l in school.lessonSets.single.lessons) {
        expect(l.periodIndex, switch (l.subjectId) {
          'sub-sp' => 1,
          'sub-ma' => 2,
          _ => 3,
        }, reason: '${l.subjectId} on day ${l.weekday}');
      }
    });

    testWidgets('a named slot has a name, is not counted and saves as one', (
      t,
    ) async {
      final school = FakeSchoolRepository();
      await _pump(t, school);
      await _openSchedule(t);
      await t.tap(find.byTooltip(de.schoolEditSchool));
      await t.pumpAndSettle();
      expect(find.text(de.schoolBellTimesHelp), findsOneWidget);

      await t.ensureVisible(find.byKey(const ValueKey('bell-add-named')));
      await t.tap(find.byKey(const ValueKey('bell-add-named')));
      await t.pumpAndSettle();
      // After the last lesson, where it starts; without a name it cannot be saved.
      final name = find.byKey(const ValueKey('bell-name-5'));
      expect(name, findsOneWidget);
      expect(find.text(de.fieldRequired), findsOneWidget);
      final save = find.descendant(
        of: find.byType(AppBar),
        matching: find.widgetWithText(TextButton, de.save),
      );
      expect(t.widget<TextButton>(save).onPressed, isNull);

      await t.enterText(name, 'Verabschiedung');
      await t.pumpAndSettle();
      expect(find.text(de.fieldRequired), findsNothing);
      // Still three counted lessons.
      expect(find.text(de.boardPeriod(3)), findsOneWidget);
      expect(find.text(de.boardPeriod(4)), findsNothing);
      await t.tap(save);
      await t.pumpAndSettle();

      final periods = school.periodSets.single;
      expect(periods.map((p) => p.index), [1, 1, 2, 2, 3, 15]);
      final named = periods.last;
      expect(named.toJson(), {
        'index': 15,
        'label': 'Verabschiedung',
        'starts_at': '10:40',
        'ends_at': '11:10',
        'kind': 'lesson',
      });
      expect(named.isNamed, isTrue);
      expect(school.lessonSets, isEmpty, reason: 'no lesson changed its slot');
      expect(find.text(de.save), findsNothing);
    });

    testWidgets('a new row starts where the day ends and has its kind\'s '
        'length', (t) async {
      final school = FakeSchoolRepository(
        data: _with([
          _period(1, '07:30', '08:15'),
          _period(15, '14:30', '14:55', label: 'Mittagstisch'),
        ]),
      );
      await _pump(t, school);
      await _openSchedule(t);
      await t.tap(find.byTooltip(de.schoolEditSchool));
      await t.pumpAndSettle();

      String text(String key) => t
          .widget<Text>(
            find.descendant(
              of: find.byKey(ValueKey(key)),
              matching: find.byType(Text),
            ),
          )
          .data!;
      Future<void> add(String key) async {
        await t.ensureVisible(find.byKey(ValueKey(key)));
        await t.tap(find.byKey(ValueKey(key)));
        await t.pumpAndSettle();
      }

      await add('bell-add-named');
      expect([text('bell-start-2'), text('bell-end-2')], ['14:55', '15:25']);
      await add('bell-add-break');
      expect([text('bell-start-3'), text('bell-end-3')], ['15:25', '15:45']);
      await add('bell-add-lesson');
      expect([text('bell-start-4'), text('bell-end-4')], ['15:45', '16:30']);
    });

    testWidgets('a break before the first lesson saves with a valid number', (
      t,
    ) async {
      final school = FakeSchoolRepository(
        data: _with([
          _period(1, '07:30', '08:00', kind: 'break'),
          _period(1, '08:00', '08:45'),
        ]),
      );
      await _pump(t, school);
      await _openSchedule(t);
      await t.tap(find.byTooltip(de.schoolEditSchool));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('bell-add-lesson')));
      await t.tap(find.byKey(const ValueKey('bell-add-lesson')));
      await t.pumpAndSettle();
      await t.tap(
        find.descendant(of: find.byType(AppBar), matching: find.text(de.save)),
      );
      await t.pumpAndSettle();
      final periods = school.periodSets.single;
      expect(periods.map(_minutes), [450, 480, 525]);
      expect(periods.every((p) => p.index >= 1 && p.index <= 15), isTrue);
      expect(periods.where((p) => !p.isBreak).map((p) => p.index), [1, 2]);
    });
  });

  group('the timetable editor', () {
    Future<FakeSchoolRepository> openEditor(
      WidgetTester t, {
      List<LessonRecord> more = const [],
    }) async {
      final d = referenceSchoolData();
      final school = FakeSchoolRepository(
        data: _with(
          [
            // Arrives last, shows first.
            ...d.periods,
            _period(15, '07:45', '08:00', label: 'Ankunft'),
          ],
          lessons: [...d.lessons, ...more],
        ),
      );
      await _pump(t, school);
      await _openSchedule(t);
      await t.tap(find.byTooltip(de.schoolEditTimetable));
      await t.pumpAndSettle();
      return school;
    }

    Future<void> save(WidgetTester t) async {
      await t.tap(find.text(de.schoolSaveTimetable));
      await t.pumpAndSettle();
    }

    testWidgets('a named slot shows its name above the first lesson', (
      t,
    ) async {
      await openEditor(t);
      expect(find.text(de.boardPeriod(15)), findsNothing);
      final name = find.text('Ankunft');
      expect(name, findsOneWidget);
      expect(
        t.getTopLeft(name).dy,
        lessThan(t.getTopLeft(find.text(de.boardPeriod(1))).dy),
      );
    });

    testWidgets('a tap switches a named slot on for the day, another off', (
      t,
    ) async {
      final school = await openEditor(t);
      final monday = find.byKey(const ValueKey('cell-1-15'));
      final tuesday = find.byKey(const ValueKey('cell-2-15'));
      await t.ensureVisible(monday);
      await t.tap(monday);
      await t.pumpAndSettle();
      // No subject dialog: the cell is on.
      expect(find.text(de.schoolPickSubject), findsNothing);
      expect(
        find.descendant(of: monday, matching: find.byIcon(Icons.check)),
        findsOneWidget,
      );
      await t.tap(tuesday);
      await t.pumpAndSettle();
      await t.tap(tuesday);
      await t.pumpAndSettle();
      expect(
        find.descendant(of: tuesday, matching: find.byIcon(Icons.check)),
        findsNothing,
      );

      await save(t);
      final sent = school.lessonSets.single.lessons;
      final slot = sent.where((l) => l.periodIndex == 15).single;
      expect(slot.weekday, 1);
      expect(
        slot.toJson(),
        allOf(
          containsPair('subject_id', null),
          containsPair('title', 'Ankunft'),
          containsPair('kind', 'lesson'),
          containsPair('week_parity', 'all'),
        ),
      );
      expect(sent, hasLength(16), reason: 'the lessons are sent too');
    });

    testWidgets('day operations carry a named slot along, under its new name', (
      t,
    ) async {
      // Entered when the slot was called "Ankommen".
      final school = await openEditor(
        t,
        more: [
          const LessonRecord(
            id: 'an-1',
            timetableId: 'tt-kid',
            weekday: 1,
            periodIndex: 15,
            title: 'Ankommen',
            note: 'mit Znüni',
          ),
        ],
      );
      await t.tap(find.byTooltip(de.schoolsUiDayMenu).first);
      await t.pumpAndSettle();
      await t.tap(find.text(de.schoolsUiCopyDay));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('copy-target-2')));
      await t.pumpAndSettle();
      await t.tap(find.text(de.schoolsUiCopyDayApply));
      await t.pumpAndSettle();

      await save(t);
      final slots = school.lessonSets.single.lessons
          .where((l) => l.periodIndex == 15)
          .toList();
      expect(slots.map((l) => l.weekday), unorderedEquals([1, 2]));
      for (final l in slots) {
        expect(l.title, 'Ankunft');
        expect(l.subjectId, isNull);
        expect(l.note, 'mit Znüni');
      }
    });
  });
}
