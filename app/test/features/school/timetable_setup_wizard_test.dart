import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/core/error/failure.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/school/application/timetable_setup_controller.dart';
import 'package:wuselwall/features/school/data/scan_repository.dart';
import 'package:wuselwall/features/school/domain/school_models.dart';
import 'package:wuselwall/features/school/domain/timetable_import.dart';
import 'package:wuselwall/features/school/ui/timetable_scan.dart';

import '../../support/fake_school.dart';
import '../../support/fakes.dart';

final de = lookupAppLocalizations(const Locale('de'));

/// A kindergarten's sheet: arrival and pick-up as named rows, a snack break, a block
/// marked "X", a subject the household has (Ma) and one it has not (Turnen).
const _kindergarten = '''
{"format":"wuselwall-timetable/1","class":"Kiga 2",
 "periods":[{"index":1,"starts":"08:20","ends":"10:00"},{"index":2,"starts":"10:20","ends":"11:40"}],
 "slots":[
   {"index":15,"label":"Ankunft","starts":"08:00","ends":"08:20"},
   {"kind":"break","label":"Znüni","starts":"10:00","ends":"10:20","after":1},
   {"index":14,"label":"Verabschiedung","starts":"11:40","ends":"11:50","after":2}],
 "lessons":[
   {"day":1,"period":1,"subject":"X"},
   {"day":1,"period":2,"subject":"Ma"},
   {"day":2,"period":1,"subject":"Turnen"},
   {"day":1,"period":15,"subject":"X","title":"Ankunft"},
   {"day":2,"period":15,"subject":"X","title":"Ankunft"},
   {"day":1,"period":14,"subject":"X","title":"Verabschiedung"}]}
''';

/// Fails the grid once, as a dropped connection would.
class _FailingLessons extends FakeSchoolRepository {
  _FailingLessons() : super(data: referenceSchoolData(withTimetable: false));

  bool fail = true;

  @override
  Future<Result<void>> setLessons({
    required String? actor,
    required String timetableId,
    required List<LessonRecord> lessons,
  }) async {
    if (fail) {
      fail = false;
      return const Err(NetworkFailure());
    }
    return super.setLessons(
      actor: actor,
      timetableId: timetableId,
      lessons: lessons,
    );
  }
}

Finder _key(String key) => find.byKey(ValueKey(key));

Future<void> _tap(WidgetTester t, String key) async {
  final target = _key(key);
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

Future<void> _next(WidgetTester t) => _tap(t, 'setup-next');

/// What a screen reader does: the tap action of the node the widget with [key] makes.
void _semanticsTap(WidgetTester t, String key) {
  final id = t.getSemantics(_key(key)).id;
  t.semantics.tap(find.semantics.byPredicate((node) => node.id == id));
}

bool _nextEnabled(WidgetTester t) =>
    t.widget<FilledButton>(_key('setup-next')).onPressed != null;

/// The app on the Stundenplan with the wizard opened over it with [args].
Future<ProviderContainer> _open(
  WidgetTester t,
  FakeSchoolRepository school, {
  TimetableSetupArgs args = const TimetableSetupArgs(),
  FakeScanRepository? scan,
  List<Override> overrides = const [],
  List<Member>? members,
  Size size = const Size(1000, 1600),
}) async {
  final container = await pumpApp(
    t,
    overrides: [
      ...baseOverrides(
        identity: FakeIdentityRepository(current: device(), members: members),
      ),
      ...overrides,
    ],
    school: school,
    scan: scan,
    size: size,
  );
  await t.tap(find.text(de.scheduleTitle).first);
  await t.pumpAndSettle();
  unawaited(
    container.read(routerProvider).push(Routes.timetableSetup, extra: args),
  );
  await t.pumpAndSettle();
  return container;
}

/// Step 1 with a new school named [name].
Future<void> _newSchool(WidgetTester t, String name) async {
  await _tap(t, 'setup-school-new');
  await t.enterText(_key('setup-new-school-name'), name);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('by hand: a kindergarten with a named slot on four days', (
    t,
  ) async {
    final school = FakeSchoolRepository(
      data: referenceSchoolData(withTimetable: false),
    );
    await _open(t, school);

    // Step 1: the only child is chosen; the school must be said.
    expect(find.text(de.schoolSetupWhoTitle), findsOneWidget);
    expect(find.text(de.schoolSetupOwnTimes), findsOneWidget);
    expect(t.widget<ChoiceChip>(_key('setup-child-$kidId')).selected, isTrue);
    await _newSchool(t, 'Kindergarten Sonnenhof');
    expect(_nextEnabled(t), isTrue);
    await _next(t);

    // Step 2: by hand moves on to the slots.
    expect(find.text(de.schoolSetupHowTitle), findsOneWidget);
    await _tap(t, 'setup-how-hand');
    expect(find.text(de.schoolSetupSlotsTitle), findsOneWidget);
    expect(find.text(de.schoolSetupSlotsFromTemplate), findsOneWidget);

    // The proposal fits: on to the day, and one more time after the last.
    expect(find.text(de.schoolSetupSlotsFine), findsOneWidget);
    await _next(t);
    expect(find.text(de.schoolSetupSlotOverviewTitle), findsOneWidget);
    await _tap(t, 'setup-slots-add');
    expect(find.text(de.schoolSetupSlotPosition(12, 12)), findsOneWidget);
    expect(find.text(de.boardPeriod(7)), findsWidgets);
    await _tap(t, 'setup-kind-named');
    await _tap(t, 'setup-slot-suggestion-3');
    expect(find.text(de.schoolSlotLunch), findsWidgets);
    // Not on Wednesday.
    await _tap(t, 'setup-slot-day-3');
    await _next(t);
    expect(find.text(de.schoolSetupSlotOverviewTitle), findsOneWidget);
    await _next(t);

    // The overview: the school will be created, the term too.
    expect(find.text(de.schoolSetupOverviewTitle), findsOneWidget);
    expect(
      find.text(de.schoolSetupSchoolNew('Kindergarten Sonnenhof')),
      findsOneWidget,
    );
    expect(school.schoolSaves, isEmpty, reason: 'nothing before Übernehmen');
    expect(find.text(de.schoolImportApply), findsOneWidget);
    await _next(t);

    expect(school.schoolSaves.single.name, 'Kindergarten Sonnenhof');
    final schoolId = school.schoolSaves.single.id ?? 'school-new-1';
    expect(school.termSaves.single.schoolId, 'school-new-1');
    expect(schoolId, 'school-new-1');
    final periods = school.periodSets.single;
    final lunch = periods.where((p) => p.label == de.schoolSlotLunch).single;
    expect(lunch.index, 15);
    expect(lunch.kind, 'lesson');
    expect(periods.where((p) => p.kind == 'lesson'), hasLength(7));
    final cells = school.lessonSets.single.lessons;
    expect(cells.map((l) => l.weekday), [1, 2, 4, 5]);
    expect(cells.every((l) => l.periodIndex == 15), isTrue);
    expect(cells.every((l) => l.title == de.schoolSlotLunch), isTrue);
    expect(cells.every((l) => l.subjectId == null), isTrue);
    // By hand goes on to the editor for the lessons.
    expect(find.text(de.schoolSaveTimetable), findsOneWidget);
  });

  testWidgets('a slot issue holds Next until it is put right', (t) async {
    final school = FakeSchoolRepository(
      data: referenceSchoolData(withTimetable: false),
    );
    await _open(t, school, args: const TimetableSetupArgs(childId: kidId));
    await _tap(t, 'setup-school-school-1');
    await _next(t);
    await _tap(t, 'setup-how-hand');
    expect(
      find.text(de.schoolSetupSlotsFromSchool('Grundschule Lindenhof')),
      findsOneWidget,
    );
    expect(
      find.text(de.schoolSetupSlotsShared('Grundschule Lindenhof')),
      findsOneWidget,
    );
    await _next(t);
    await _tap(t, 'setup-slots-add');
    await _tap(t, 'setup-kind-named');
    // A named time without a name.
    expect(find.text(de.schoolSetupSlotNoName), findsOneWidget);
    await _next(t);
    expect(find.text(de.schoolSetupFixSlots), findsOneWidget);
    expect(_nextEnabled(t), isFalse);

    // The marked row leads back to its screen.
    await _tap(t, 'setup-slot-row-5');
    await t.enterText(_key('setup-slot-name'), 'Mittagstisch');
    await t.pumpAndSettle();
    await _next(t);
    expect(find.text(de.schoolSetupFixSlots), findsNothing);
    expect(_nextEnabled(t), isTrue);
  });

  testWidgets('an import: named slots, an "X" as Unterricht, a subject taken '
      'as an existing one', (t) async {
    final school = FakeSchoolRepository(
      data: referenceSchoolData(withTimetable: false),
    );
    await _open(
      t,
      school,
      args: TimetableSetupArgs(
        childId: kidId,
        import: parseTimetableImport(_kindergarten),
      ),
    );
    await _newSchool(t, 'Kindergarten');
    await _next(t);
    // The way in is known: no step 2.
    expect(find.text(de.schoolSetupHowTitle), findsNothing);
    expect(find.text(de.schoolSetupSlotsFromSheet), findsOneWidget);
    expect(find.text('Ankunft'), findsOneWidget);

    // One by one: the arrival first, a named time.
    await _tap(t, 'setup-slots-walk');
    expect(find.text(de.schoolSetupSlotPosition(1, 5)), findsOneWidget);
    expect(
      t.widget<TextField>(_key('setup-slot-name')).controller!.text,
      'Ankunft',
    );
    for (var i = 0; i < 5; i++) {
      await _next(t);
    }
    expect(find.text(de.schoolSetupSlotOverviewTitle), findsOneWidget);
    await _next(t);

    // The "X": general teaching, proposed as "Unterricht".
    expect(find.text(de.schoolSetupSubjectPosition(1, 2)), findsOneWidget);
    expect(find.text(de.schoolSetupSubjectGenericHelp('X')), findsOneWidget);
    expect(
      t.widget<TextField>(_key('setup-subject-name')).controller!.text,
      de.schoolSetupGenericSubject,
    );
    await _next(t);

    // "Turnen" is Sport.
    expect(find.text(de.schoolSetupSubjectWord('Turnen')), findsOneWidget);
    await _tap(t, 'setup-subject-same');
    await t.tap(_key('setup-subject-target'));
    await t.pumpAndSettle();
    await t.tap(find.text('Sport (Sp)').last);
    await t.pumpAndSettle();
    await _next(t);

    expect(find.text(de.schoolSetupOverviewTitle), findsOneWidget);
    expect(find.text(de.schoolSetupSubjectMapped('Turnen', 'Sport')), findsOne);
    expect(find.text('${de.schoolSetupGenericSubject} (X)'), findsOneWidget);
    await _next(t);

    expect(school.schoolSaves.single.name, 'Kindergarten');
    final created = school.subjectSaves.where((s) => s.id.isEmpty).single;
    expect(created.name, de.schoolSetupGenericSubject);
    expect(created.shortName, 'X');
    final sport = school.subjectSaves.where((s) => s.id == 'sub-sp').single;
    expect(sport.aliases, ['Turnen']);
    expect(school.timetableSaves.single.classLabel, 'Kiga 2');
    final grid = school.lessonSets.single.lessons;
    final named = grid.where((l) => l.subjectId == null).toList();
    expect(
      {for (final l in named) (l.weekday, l.periodIndex, l.title)},
      {(1, 15, 'Ankunft'), (2, 15, 'Ankunft'), (1, 14, 'Verabschiedung')},
    );
    expect(
      grid.where((l) => l.weekday == 2 && l.periodIndex == 1).single.subjectId,
      'sub-sp',
    );
    expect(
      grid.where((l) => l.weekday == 1 && l.periodIndex == 2).single.subjectId,
      'sub-ma',
    );
    // Back where the setup was opened, with a word.
    expect(find.text(de.schoolImportApplied), findsOneWidget);
    expect(_key('setup-next'), findsNothing);
  });

  testWidgets('a subject left out drops its lessons', (t) async {
    final school = FakeSchoolRepository(
      data: referenceSchoolData(withTimetable: false),
    );
    await _open(
      t,
      school,
      args: TimetableSetupArgs(
        childId: kidId,
        import: parseTimetableImport(
          '{"lessons":[{"day":"Mo","period":1,"subject":"Ma"},'
          '{"day":"Di","period":1,"subject":"En","name":"Englisch"}]}',
        ),
      ),
    );
    // The one school is preselected: one tap.
    expect(_nextEnabled(t), isTrue);
    await _next(t);
    await _next(t);
    await _next(t);
    expect(find.text(de.schoolSetupSubjectWord('En')), findsOneWidget);
    await _tap(t, 'setup-subject-skip');
    await _next(t);
    expect(find.text(de.schoolSetupSubjectsLeftOut('En')), findsOneWidget);
    await _next(t);
    expect(school.subjectSaves, isEmpty);
    expect(school.periodSets, isEmpty, reason: 'the slots did not change');
    expect(school.lessonSets.single.lessons.map((l) => l.subjectId), [
      'sub-ma',
    ]);
  });

  testWidgets('a failed write names its step and the retry finishes it', (
    t,
  ) async {
    final school = _FailingLessons();
    await _open(t, school, args: const TimetableSetupArgs(childId: kidId));
    await _newSchool(t, 'Kindergarten');
    await _next(t);
    await _tap(t, 'setup-how-hand');
    await _next(t);
    await _next(t);
    await _next(t);
    expect(find.byKey(const ValueKey('setup-failed')), findsOneWidget);
    expect(find.text(de.schoolSetupFailedLessons), findsOneWidget);
    expect(find.text(de.retry), findsOneWidget);
    expect(school.schoolSaves, hasLength(1));

    await _next(t);
    expect(school.schoolSaves, hasLength(1), reason: 'not created twice');
    expect(school.termSaves, hasLength(1));
    expect(school.periodSets, hasLength(1));
    expect(school.lessonSets, hasLength(1));
    expect(find.text(de.schoolSaveTimetable), findsOneWidget);
  });

  testWidgets('leaving with edits asks first', (t) async {
    final school = FakeSchoolRepository(
      data: referenceSchoolData(withTimetable: false),
    );
    await _open(t, school);
    await _newSchool(t, 'Kita');
    await _tap(t, 'setup-close');
    expect(find.text(de.schoolSetupLeaveTitle), findsOneWidget);
    await _tap(t, 'setup-leave-stay');
    expect(find.text(de.schoolSetupWhoTitle), findsOneWidget);
    await _tap(t, 'setup-close');
    await _tap(t, 'setup-leave-discard');
    expect(find.text(de.schoolSetupWhoTitle), findsNothing);
    expect(school.schoolSaves, isEmpty);
  });

  testWidgets('the photo way reads the sheet on the server and goes on', (
    t,
  ) async {
    final school = FakeSchoolRepository(
      data: referenceSchoolData(withTimetable: false),
    );
    final scan = FakeScanRepository(
      result: ScanResult(
        import: parseTimetableImport(_kindergarten),
        placed: 6,
        unplaced: 2,
      ),
    );
    await _open(
      t,
      school,
      scan: scan,
      overrides: [
        filePickerProvider.overrideWithValue(
          () async =>
              PickedFile(bytes: Uint8List.fromList([1, 2, 3]), name: 'a.pdf'),
        ),
      ],
    );
    await _newSchool(t, 'Kindergarten');
    await _next(t);
    await _tap(t, 'setup-how-photo');
    await _tap(t, 'scan-file');
    expect(scan.scans.single.mime, 'application/pdf');
    expect(find.text(de.schoolSetupSlotsFromSheet), findsOneWidget);
    await _next(t);
    await _next(t);
    await _tap(t, 'setup-subjects-all');
    expect(find.text(de.schoolScanWarnUnplaced(2)), findsOneWidget);
  });

  testWidgets('every step fits a phone with large text', (t) async {
    final school = FakeSchoolRepository(
      data: referenceSchoolData(withTimetable: false),
    );
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(
      t,
      school,
      args: TimetableSetupArgs(
        childId: kidId,
        import: parseTimetableImport(_kindergarten),
      ),
    );
    t.view.physicalSize = const Size(390, 844);
    await t.pumpAndSettle();
    await _newSchool(t, 'Kindergarten Sonnenblume am Bach');
    await _next(t);
    await _tap(t, 'setup-slots-walk');
    for (var i = 0; i < 5; i++) {
      expect(t.takeException(), isNull);
      await _next(t);
    }
    await _next(t);
    await _next(t);
    await _next(t);
    expect(find.text(de.schoolSetupOverviewTitle), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  group('a subject taken as an existing one', () {
    // "Turnen" has no suggestion, "Tu" is Sport by the scan, "Ma" is known.
    const sheet =
        '{"lessons":['
        '{"day":"Mo","period":1,"subject":"Turnen"},'
        '{"day":"Mo","period":2,"subject":"Tu","like":"Sport"},'
        '{"day":"Mo","period":3,"subject":"Ma"}]}';

    testWidgets('waits for the parent to choose: nothing is selected', (
      t,
    ) async {
      final school = FakeSchoolRepository(
        data: referenceSchoolData(withTimetable: false),
      );
      await _open(
        t,
        school,
        args: TimetableSetupArgs(
          childId: kidId,
          import: parseTimetableImport(sheet),
        ),
      );
      await _next(t);
      await _next(t);
      await _next(t);
      expect(find.text(de.schoolSetupSubjectWord('Turnen')), findsOneWidget);
      await _tap(t, 'setup-subject-same');
      expect(
        t
            .widget<DropdownButtonFormField<String>>(
              _key('setup-subject-target'),
            )
            .initialValue,
        isNull,
        reason: 'the picker stays empty until a subject is chosen',
      );
      expect(_nextEnabled(t), isFalse);

      // The way to the overview stops here, too.
      await _tap(t, 'setup-subjects-all');
      expect(find.text(de.schoolSetupSubjectWord('Turnen')), findsOneWidget);
      expect(find.text(de.schoolSetupOverviewTitle), findsNothing);

      await t.tap(_key('setup-subject-target'));
      await t.pumpAndSettle();
      await t.tap(find.text('Sport (Sp)').last);
      await t.pumpAndSettle();
      expect(_nextEnabled(t), isTrue);
      await _next(t);
    });

    testWidgets('a match the scan made is preselected, and the overview lists '
        'every automatic match', (t) async {
      final school = FakeSchoolRepository(
        data: referenceSchoolData(withTimetable: false),
      );
      await _open(
        t,
        school,
        args: TimetableSetupArgs(
          childId: kidId,
          import: parseTimetableImport(sheet),
        ),
      );
      await _next(t);
      await _next(t);
      await _next(t);
      // "Turnen" first (skipped), then "Tu": already Sport.
      await _tap(t, 'setup-subject-skip');
      await _next(t);
      expect(find.text(de.schoolSetupSubjectWord('Tu')), findsOneWidget);
      expect(_nextEnabled(t), isTrue);
      expect(
        t
            .widget<DropdownButtonFormField<String>>(
              _key('setup-subject-target'),
            )
            .initialValue,
        'sub-sp',
      );
      await _next(t);

      expect(
        find.text(de.schoolSetupSubjectMapped('Tu', 'Sport')),
        findsOneWidget,
      );
      // "Ma" matched by itself and is told as well.
      expect(
        find.text(
          de.schoolSetupSubjectsKnown(
            de.schoolSetupSubjectMapped('Ma', 'Mathematik'),
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('is not offered where the household has no subject', (t) async {
      final d = referenceSchoolData(withTimetable: false);
      final school = FakeSchoolRepository(
        data: SchoolData(
          schools: d.schools,
          periods: d.periods,
          terms: d.terms,
          subjects: const [],
          timetables: d.timetables,
          lessons: d.lessons,
          exceptions: d.exceptions,
          holidays: d.holidays,
        ),
      );
      await _open(
        t,
        school,
        args: TimetableSetupArgs(
          childId: kidId,
          import: parseTimetableImport(sheet),
        ),
      );
      await _next(t);
      await _next(t);
      await _next(t);
      expect(find.text(de.schoolSetupSubjectWord('Turnen')), findsOneWidget);
      expect(_key('setup-subject-create'), findsOneWidget);
      expect(_key('setup-subject-skip'), findsOneWidget);
      expect(_key('setup-subject-same'), findsNothing);
    });
  });

  group('a sheet that names a child or a school', () {
    const paul = 'p-paul';
    final children = [(id: kidId, name: 'Anna'), (id: paul, name: 'Paul')];
    final data = referenceSchoolData(withTimetable: false, secondSchool: true);
    final sheet = parseTimetableImport(
      '{"member":"Paul","school":"Gymnasium Lindenhof",'
      '"lessons":[{"day":"Mo","period":1,"subject":"Ma"}]}',
    );
    final elsewhere = parseTimetableImport(
      '{"member":"Paul","school":"Kita Sonne",'
      '"lessons":[{"day":"Mo","period":1,"subject":"Ma"}]}',
    );

    (ProviderContainer, TimetableSetupNotifier) wizard(
      TimetableSetupArgs args,
    ) {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      c.listen(timetableSetupProvider, (_, _) {});
      final n = c.read(timetableSetupProvider.notifier)
        ..begin(
          data,
          args,
          children: children,
          genericSubjectName: 'Unterricht',
        );
      return (c, n);
    }

    SetupWizardState stateOf(ProviderContainer c) =>
        c.read(timetableSetupProvider)!;

    test('decides who and where when nobody did', () {
      final (c, n) = wizard(const TimetableSetupArgs());
      expect(stateOf(c).draft.childId, isNull);
      n.chooseImport(sheet, data, way: SetupWay.text);
      expect(stateOf(c).draft.childId, paul);
      expect(stateOf(c).draft.schoolId, secondSchoolId);
      expect(stateOf(c).schoolChosen, isTrue);
      expect(sheetDisagreement(stateOf(c).draft, data, children), (
        child: null,
        school: null,
      ));
    });

    test(
      'is ignored where a child and a school were asked for, and says so',
      () {
        final (c, n) = wizard(
          const TimetableSetupArgs(childId: kidId, schoolId: 'school-1'),
        );
        n.chooseImport(sheet, data, way: SetupWay.photo);
        expect(stateOf(c).draft.childId, kidId);
        expect(stateOf(c).draft.schoolId, 'school-1');
        expect(sheetDisagreement(stateOf(c).draft, data, children), (
          child: 'Paul',
          school: 'Gymnasium Lindenhof',
        ));
      },
    );

    test('is ignored where a person chose on step 1', () {
      final (c, n) = wizard(const TimetableSetupArgs());
      n
        ..chooseChild(kidId, data)
        ..chooseSchool('school-1', data)
        ..chooseImport(sheet, data, way: SetupWay.text);
      expect(stateOf(c).draft.childId, kidId);
      expect(stateOf(c).draft.schoolId, 'school-1');
    });

    test('a school the household has not is proposed only while none was '
        'chosen', () {
      final (c, n) = wizard(const TimetableSetupArgs());
      n.chooseImport(elsewhere, data, way: SetupWay.text);
      expect(stateOf(c).draft.schoolId, isNull, reason: 'not taken by itself');
      expect(n.chooseNewSchool(data), 'Kita Sonne');

      final (c2, n2) = wizard(const TimetableSetupArgs(schoolId: 'school-1'));
      n2.chooseImport(elsewhere, data, way: SetupWay.text);
      expect(stateOf(c2).draft.schoolId, 'school-1');
      expect(n2.chooseNewSchool(data), '');
    });

    testWidgets('the slots and the overview tell what the sheet names', (
      t,
    ) async {
      final school = FakeSchoolRepository(data: data);
      await _open(
        t,
        school,
        args: TimetableSetupArgs(
          childId: kidId,
          schoolId: 'school-1',
          import: sheet,
        ),
        members: [
          ...testMembers,
          const Member(
            id: paul,
            displayName: 'Paul',
            color: Color(0xFF3366CC),
            role: Role.member,
            active: true,
            isChild: true,
            hasAccount: false,
          ),
        ],
      );
      expect(t.widget<ChoiceChip>(_key('setup-child-$kidId')).selected, isTrue);
      await _next(t);
      expect(
        find.text(de.schoolSetupSheetChild('Paul', 'Anna')),
        findsOneWidget,
      );
      expect(
        find.text(
          de.schoolSetupSheetSchool(
            'Gymnasium Lindenhof',
            'Grundschule Lindenhof',
          ),
        ),
        findsOneWidget,
      );
      await _next(t);
      await _next(t);
      expect(find.text(de.schoolSetupOverviewTitle), findsOneWidget);
      expect(
        find.text(de.schoolSetupSheetChild('Paul', 'Anna')),
        findsOneWidget,
      );
      expect(
        find.text(
          de.schoolSetupSheetSchool(
            'Gymnasium Lindenhof',
            'Grundschule Lindenhof',
          ),
        ),
        findsOneWidget,
        reason: 'once: the notice stands for the older warning',
      );
      expect(
        find.text(de.schoolImportWarnSchoolDiffers('Gymnasium Lindenhof')),
        findsNothing,
      );
    });
  });

  group('the screens', () {
    final kindergarten = parseTimetableImport(_kindergarten);

    /// By hand to a new school's slot screens, or through a sheet to them.
    Future<ProviderContainer> walk(WidgetTester t, {Size? size}) async {
      final c = await _open(
        t,
        FakeSchoolRepository(data: referenceSchoolData(withTimetable: false)),
        args: TimetableSetupArgs(childId: kidId, import: kindergarten),
      );
      // A phone only once the tab is open: the tab bar needs the default size.
      if (size != null) {
        t.view.physicalSize = size;
        await t.pumpAndSettle();
      }
      await _newSchool(t, 'Kindergarten');
      await _next(t);
      return c;
    }

    testWidgets('the time buttons and the colour dots take a screen reader\'s '
        'tap', (t) async {
      final handle = t.ensureSemantics();
      await walk(t);
      await _tap(t, 'setup-slots-walk');

      final start = t.getSemantics(_key('setup-slot-start'));
      expect(start.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      expect(start.label, contains('8:00'));
      _semanticsTap(t, 'setup-slot-start');
      await t.pumpAndSettle();
      expect(_key('time-wheel-done'), findsOneWidget);
      await _tap(t, 'time-wheel-done');
      handle.dispose();
    });

    testWidgets('the colours can be chosen by a screen reader', (t) async {
      final handle = t.ensureSemantics();
      final c = await _open(
        t,
        FakeSchoolRepository(data: referenceSchoolData(withTimetable: false)),
        args: TimetableSetupArgs(
          childId: kidId,
          import: parseTimetableImport(
            '{"lessons":[{"day":"Mo","period":1,"subject":"Turnen"}]}',
          ),
        ),
      );
      await _next(t);
      await _next(t);
      await _next(t);
      expect(find.text(de.schoolSetupSubjectWord('Turnen')), findsOneWidget);

      final dot = t.getSemantics(_key('setup-subject-tint-lilac'));
      expect(dot.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      expect(dot.label, de.extCalColourOption(3));
      _semanticsTap(t, 'setup-subject-tint-lilac');
      await t.pumpAndSettle();
      await t.pumpAndSettle();
      expect(
        c.read(timetableSetupProvider)!.draft.decisions['turnen']?.tint,
        'lilac',
      );
      expect(
        find.descendant(
          of: _key('setup-subject-tint-lilac'),
          matching: find.byIcon(Icons.check),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('closing the wizard opened by its address goes home', (
      t,
    ) async {
      final c = await pumpApp(
        t,
        overrides: baseOverrides(
          identity: FakeIdentityRepository(current: device()),
        ),
        school: FakeSchoolRepository(
          data: referenceSchoolData(withTimetable: false),
        ),
      );
      c.read(routerProvider).go(Routes.timetableSetup);
      await t.pumpAndSettle();
      expect(find.text(de.schoolSetupWhoTitle), findsOneWidget);
      await _tap(t, 'setup-close');
      expect(find.text(de.schoolSetupWhoTitle), findsNothing);
      expect(
        find.text(de.scheduleTitle),
        findsWidgets,
        reason: 'home, not blank',
      );
    });

    testWidgets('after the write the wizard opened by its address goes home', (
      t,
    ) async {
      final school = FakeSchoolRepository(
        data: referenceSchoolData(withTimetable: false),
      );
      final c = await pumpApp(
        t,
        overrides: baseOverrides(
          identity: FakeIdentityRepository(current: device()),
        ),
        school: school,
      );
      c
          .read(routerProvider)
          .go(
            Routes.timetableSetup,
            extra: TimetableSetupArgs(
              childId: kidId,
              import: parseTimetableImport(
                '{"lessons":[{"day":"Mo","period":1,"subject":"Ma"}]}',
              ),
            ),
          );
      await t.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        await _next(t);
      }
      expect(school.lessonSets, hasLength(1));
      expect(find.text(de.schoolImportApplied), findsOneWidget);
      expect(_key('setup-next'), findsNothing);
      expect(find.text(de.scheduleTitle), findsWidgets);
    });

    testWidgets('leaving: going on is the filled action, discarding a plain '
        'one in the warning colour', (t) async {
      await _open(
        t,
        FakeSchoolRepository(data: referenceSchoolData(withTimetable: false)),
      );
      await _newSchool(t, 'Kita');
      await _tap(t, 'setup-close');
      expect(_key('setup-leave-stay'), findsOneWidget);
      expect(t.widget<Widget>(_key('setup-leave-stay')), isA<FilledButton>());
      final discard = t.widget<TextButton>(_key('setup-leave-discard'));
      final error = Theme.of(t.element(_key('setup-leave-discard')))
          .colorScheme
          .error;
      expect(discard.style?.foregroundColor?.resolve({}), error);
      // The stay button is right of the discard one, where the main action sits.
      expect(
        t.getTopLeft(_key('setup-leave-stay')).dx,
        greaterThan(t.getTopLeft(_key('setup-leave-discard')).dx),
      );
    });

    testWidgets('the step line does not change its total once it is known', (
      t,
    ) async {
      await _open(
        t,
        FakeSchoolRepository(data: referenceSchoolData(withTimetable: false)),
      );
      await _newSchool(t, 'Kita');
      expect(find.text(de.schoolSetupStepOpen(1)), findsWidgets);
      await _next(t);
      expect(find.text(de.schoolSetupStepOpen(2)), findsWidgets);
      expect(find.textContaining('Schritt 2 von'), findsNothing);
      await _tap(t, 'setup-how-text');
      await t.enterText(
        _key('import-paste'),
        '{"lessons":[{"day":"Mo","period":1,"subject":"Turnen"}]}',
      );
      await t.pumpAndSettle();
      await _tap(t, 'import-read');
      for (final step in [3, 4, 5, 6]) {
        expect(
          find.text(de.schoolSetupStep(step - (step > 3 ? 0 : 0), 6)),
          findsWidgets,
        );
        if (step < 6) await _next(t);
      }
    });

    testWidgets('a break may carry a name; the times come first on a phone', (
      t,
    ) async {
      final c = await walk(t, size: const Size(390, 844));
      await _tap(t, 'setup-slots-walk');
      // The arrival is a named time: times first, then the kind, then name and days.
      final start = t.getTopLeft(_key('setup-slot-start'));
      final end = t.getTopLeft(_key('setup-slot-end'));
      expect(end.dy, start.dy, reason: 'side by side');
      expect(end.dx, greaterThan(start.dx));
      expect(
        t.getBottomLeft(_key('setup-slot-start')).dy,
        lessThan(t.getTopLeft(_key('setup-back')).dy),
        reason: 'above the fold',
      );
      expect(start.dy, lessThan(t.getTopLeft(_key('setup-kind-lesson')).dy));
      expect(
        t.getTopLeft(_key('setup-kind-named')).dy,
        lessThan(t.getTopLeft(_key('setup-slot-name')).dy),
      );

      // On: the first lesson, then the break the sheet calls "Znüni".
      await _next(t);
      await _next(t);
      expect(
        t.widget<TextField>(_key('setup-slot-name')).controller!.text,
        'Znüni',
      );
      expect(find.text(de.schoolSetupBreakName), findsOneWidget);
      await t.enterText(_key('setup-slot-name'), '');
      await t.pumpAndSettle();
      final slots = c.read(timetableSetupProvider)!.draft.slots;
      expect(slots.where((s) => s.isBreak).single.label, isEmpty);
      await t.enterText(_key('setup-slot-name'), 'Pausenbrot');
      await t.pumpAndSettle();
      expect(
        c
            .read(timetableSetupProvider)!
            .draft
            .slots
            .where((s) => s.isBreak)
            .single
            .label,
        'Pausenbrot',
      );
      expect(find.text('Pausenbrot'), findsWidgets, reason: 'the title');
    });

    testWidgets('the slots line up in columns', (t) async {
      await walk(t);
      final first = _key('setup-intro-slot-1');
      final second = _key('setup-intro-slot-3');
      Offset at(Finder line, Finder what) =>
          t.getTopLeft(find.descendant(of: line, matching: what));
      final dash = find.textContaining('–');
      expect(at(first, dash).dx, at(second, dash).dx);
      expect(
        at(first, find.text(de.boardPeriod(1))).dx,
        at(second, find.text(de.boardPeriod(2))).dx,
      );
      expect(
        at(first, find.text(de.boardPeriod(1))).dx,
        greaterThan(at(first, dash).dx + 40),
        reason: 'the title has its own column right of the times',
      );
    });

    testWidgets('the overview grid fits a phone, a long name is cut with an '
        'ellipsis, a named cell is a check mark with the name', (t) async {
      final handle = t.ensureSemantics();
      await walk(t, size: const Size(390, 844));
      await _next(t);
      await _next(t);
      // The way to the overview: the subjects are not looked at one by one.
      await _tap(t, 'setup-subjects-all');
      expect(find.text(de.schoolSetupOverviewTitle), findsOneWidget);
      await t.ensureVisible(find.text('Fr'));
      await t.pumpAndSettle();
      expect(
        t.getTopRight(find.text('Fr')).dx,
        lessThanOrEqualTo(390 - 16),
        reason: 'Friday is on screen',
      );
      final scrollbar = t.widget<Scrollbar>(
        find.ancestor(
          of: _key('import-preview-scroll-focus'),
          matching: find.byType(Scrollbar),
        ),
      );
      expect(scrollbar.thumbVisibility, isFalse, reason: 'nothing to scroll');
      // Never broken inside the word: one line.
      expect(t.getSize(find.text('Verabschiedung')).height, lessThan(20));
      final check = find.byWidgetPredicate(
        (w) => w is Icon && w.semanticLabel == 'Ankunft',
      );
      expect(check, findsWidgets);
      expect(find.text('Ankunft'), findsOneWidget, reason: 'the row only');
      handle.dispose();
    });

    testWidgets('where the days do not fit the grid scrolls, its scrollbar '
        'always in view', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await walk(t, size: const Size(390, 844));
      await _next(t);
      await _next(t);
      await _tap(t, 'setup-subjects-all');
      await t.ensureVisible(find.text('Mo'));
      final scrollbar = t.widget<Scrollbar>(
        find.ancestor(
          of: _key('import-preview-scroll-focus'),
          matching: find.byType(Scrollbar),
        ),
      );
      expect(scrollbar.thumbVisibility, isTrue);
      expect(t.takeException(), isNull);
    });
  });
}
