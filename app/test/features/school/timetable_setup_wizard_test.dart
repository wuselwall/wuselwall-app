import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/core/error/failure.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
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

bool _nextEnabled(WidgetTester t) =>
    t.widget<FilledButton>(_key('setup-next')).onPressed != null;

/// The app on the Stundenplan with the wizard opened over it with [args].
Future<ProviderContainer> _open(
  WidgetTester t,
  FakeSchoolRepository school, {
  TimetableSetupArgs args = const TimetableSetupArgs(),
  FakeScanRepository? scan,
  List<Override> overrides = const [],
  Size size = const Size(1000, 1600),
}) async {
  final container = await pumpApp(
    t,
    overrides: [
      ...baseOverrides(identity: FakeIdentityRepository(current: device())),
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
}
