import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/school/application/school_providers.dart';

import '../support/fake_school.dart';
import '../support/fakes.dart';

final de = lookupAppLocalizations(const Locale('de'));

/// Anna's sheet: two subjects the household has, one it has not, a care row.
const _payload = '''
{"format": "wuselwall-timetable/1", "member": "Anna", "class": "3b",
 "lessons": [
   {"day": "Mo", "period": 1, "subject": "Ma", "room": "R1"},
   {"day": "Mo", "period": 2, "subject": "D"},
   {"day": "Di", "period": 1, "subject": "En", "name": "Englisch"}
 ],
 "care": [{"title": "Hort", "days": ["Mo"], "starts": "13:30", "ends": "15:30"}]}
''';

Future<void> _openSchedule(WidgetTester t) async {
  await t.tap(find.text(de.scheduleTitle));
  await t.pumpAndSettle();
}

/// The Stundenplan, its child without a timetable, the import menu's paste way and
/// [text] read: the guided setup opens.
Future<void> _paste(WidgetTester t, String text) async {
  await _openSchedule(t);
  await t.tap(find.widgetWithText(OutlinedButton, de.schoolImportAction));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const ValueKey('import-way-text')));
  await t.pumpAndSettle();
  expect(find.text(de.schoolImportPasteTitle), findsOneWidget);
  expect(find.text(de.schoolImportCopyPrompt), findsNothing);
  expect(find.text(de.schoolImportPasteIntro), findsOneWidget);
  await t.enterText(find.byKey(const ValueKey('import-paste')), text);
  await t.pumpAndSettle();
  await t.tap(find.byKey(const ValueKey('import-read')));
  await t.pumpAndSettle();
}

/// The setup's Next (Übernehmen on its overview).
Future<void> _next(WidgetTester t) async {
  final next = find.byKey(const ValueKey('setup-next'));
  await t.ensureVisible(next);
  await t.pumpAndSettle();
  await t.tap(next);
  await t.pumpAndSettle();
}

/// A text inside the overview's grid (the subject lists print subject names too).
Finder _inGrid(String text) =>
    find.descendant(of: find.byType(Table), matching: find.text(text));

void main() {
  testWidgets('paste import: the guided setup, then one tap writes everything', (
    t,
  ) async {
    final school = FakeSchoolRepository(
      data: referenceSchoolData(withTimetable: false),
    );
    await pumpApp(
      t,
      overrides: baseOverrides(
        identity: FakeIdentityRepository(current: device()),
      ),
      school: school,
    );
    await _paste(t, _payload);

    // The child and the one school are chosen: one tap. The way is known.
    expect(find.text(de.schoolSetupWhoTitle), findsOneWidget);
    await _next(t);
    expect(find.text(de.schoolSetupHowTitle), findsNothing);
    expect(
      find.text(de.schoolSetupSlotsFromSchool('Grundschule Lindenhof')),
      findsOneWidget,
    );
    await _next(t);
    await _next(t);
    // The one new subject, on its own screen.
    expect(find.text(de.schoolSetupSubjectPosition(1, 1)), findsOneWidget);
    expect(find.text(de.schoolSetupSubjectWord('En')), findsOneWidget);
    await _next(t);

    // The overview: the child, the count, the term, the new subject.
    expect(find.text(de.schoolSetupOverviewTitle), findsOneWidget);
    expect(
      find.text(
        '${de.schoolImportLessons(3)} · ${de.schoolEditorClass} 3b · ${de.schoolCycleWeekly}',
      ),
      findsOneWidget,
    );
    expect(
      find.text(de.schoolImportTermExisting('Schuljahr 2026/27')),
      findsOneWidget,
    );
    expect(find.text('Englisch (En)'), findsOneWidget);
    // The grid names each subject under its short name, the row header shows the span.
    expect(_inGrid('Mathematik'), findsOneWidget);
    expect(_inGrid('Deutsch'), findsOneWidget);
    expect(
      t.widget<Text>(find.byKey(const ValueKey('import-cell-name-2-1'))).data,
      'Englisch',
    );
    expect(_inGrid('8–8:45'), findsOneWidget);
    expect(school.subjectSaves, isEmpty, reason: 'nothing before Übernehmen');

    await _next(t);

    expect(school.subjectSaves.single.name, 'Englisch');
    expect(school.subjectSaves.single.shortName, 'En');
    expect(
      school.termSaves,
      isEmpty,
      reason: 'the reference term covers today',
    );
    expect(school.periodSets, isEmpty, reason: "the school's times stay");
    expect(school.timetableSaves.single.profileId, kidId);
    expect(school.timetableSaves.single.classLabel, '3b');
    final sent = school.lessonSets.single.lessons;
    expect(sent, hasLength(4));
    expect(sent[0].toJson(), containsPair('subject_id', 'sub-ma'));
    expect(sent[0].toJson(), containsPair('room', 'R1'));
    expect(sent[2].toJson(), containsPair('subject_id', 'sub-new-1'));
    expect(sent[3].toJson(), containsPair('kind', 'care'));
    expect(sent[3].toJson(), containsPair('title', 'Hort'));
    expect(find.text(de.schoolImportApplied), findsOneWidget);
  });

  testWidgets('a new subject taken as an existing one remembers the word', (
    t,
  ) async {
    final school = FakeSchoolRepository(
      data: referenceSchoolData(withTimetable: false),
    );
    await pumpApp(
      t,
      overrides: baseOverrides(
        identity: FakeIdentityRepository(current: device()),
      ),
      school: school,
    );
    // "Mathe" is new to the household; the scan's like-word points at Mathematik, the
    // parent takes "Rechnen" as Deutsch by hand.
    await _paste(t, '''
{"format": "wuselwall-timetable/1", "lessons": [
  {"day": "Mo", "period": 1, "subject": "Mathe", "like": "Ma"},
  {"day": "Di", "period": 1, "subject": "Rechnen"}
]}''');
    await _next(t);
    await _next(t);
    await _next(t);
    // The suggestion is preselected; the other one is new until chosen.
    expect(find.text(de.schoolSetupSubjectWord('Mathe')), findsOneWidget);
    expect(
      t
          .widget<DropdownButton<String>>(
            find.descendant(
              of: find.byKey(const ValueKey('setup-subject-target')),
              matching: find.byType(DropdownButton<String>),
            ),
          )
          .value,
      'sub-ma',
    );
    await _next(t);
    expect(find.text(de.schoolSetupSubjectWord('Rechnen')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('setup-subject-same')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('setup-subject-target')));
    await t.pumpAndSettle();
    await t.tap(find.text('Deutsch (D)').last);
    await t.pumpAndSettle();
    await _next(t);
    expect(
      _inGrid('Deutsch'),
      findsOneWidget,
      reason: 'Di/1 shows the subject taken',
    );

    await _next(t);
    // Both existing subjects remember the sheet's word; nothing was created.
    expect(school.subjectSaves.map((s) => s.id), ['sub-ma', 'sub-d']);
    expect(school.subjectSaves[0].aliases, ['Mathe']);
    expect(school.subjectSaves[1].aliases, ['Rechnen']);
    final sent = school.lessonSets.single.lessons;
    expect(sent.map((l) => l.subjectId), ['sub-ma', 'sub-d']);
  });

  testWidgets('on a phone the grid keeps the names for a long press', (
    t,
  ) async {
    final school = FakeSchoolRepository(
      data: referenceSchoolData(withTimetable: false),
    );
    await pumpApp(
      t,
      overrides: baseOverrides(
        identity: FakeIdentityRepository(current: device()),
      ),
      school: school,
    );
    await _paste(t, _payload);
    await _next(t);
    await _next(t);
    await _next(t);
    await _next(t);
    expect(find.text(de.schoolSetupOverviewTitle), findsOneWidget);
    // Phone width only for the overview: the tab bar needs the default size.
    t.view.physicalSize = const Size(390, 844);
    await t.pumpAndSettle();
    await t.ensureVisible(find.byType(Table));
    await t.pumpAndSettle();

    // Five columns leave no room for a name or a room: the cell shows the short name
    // only and a long press tells the rest.
    expect(_inGrid('Mathematik'), findsNothing);
    expect(_inGrid('R1'), findsNothing);
    expect(find.byKey(const ValueKey('import-cell-name-2-1')), findsNothing);
    expect(
      _inGrid('Ma'),
      findsOneWidget,
      reason: 'the short name stays visible',
    );
    // Five days fit a phone's width; at large text they no longer do, and the grid
    // scrolls sideways instead of squeezing the days.
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpAndSettle();
    await t.ensureVisible(find.byType(Table));
    await t.pumpAndSettle();

    // The grid is also reachable without a pointer; arrow keys reveal the
    // clipped weekdays without moving the page's vertical scroll position.
    Focus.of(t.element(find.byType(Table))).requestFocus();
    await t.pump();
    final horizontal = t.state<ScrollableState>(
      find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.right,
      ),
    );
    final start = horizontal.position.pixels;
    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await t.pump();
    expect(horizontal.position.pixels, greaterThan(start));
    await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await t.pump();
    expect(horizontal.position.pixels, start);

    final tip = find.byTooltip('Ma · Mathematik · R1');
    expect(tip, findsOneWidget);
    await t.longPress(tip);
    await t.pump(const Duration(milliseconds: 200));
    expect(find.text('Ma · Mathematik · R1'), findsOneWidget);
  });

  testWidgets('a text that is no payload says why, and nothing is written', (
    t,
  ) async {
    final school = FakeSchoolRepository(
      data: referenceSchoolData(withTimetable: false),
    );
    await pumpApp(
      t,
      overrides: baseOverrides(
        identity: FakeIdentityRepository(current: device()),
      ),
      school: school,
    );
    await _openSchedule(t);
    await t.tap(find.widgetWithText(OutlinedButton, de.schoolImportAction));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('import-way-text')));
    await t.pumpAndSettle();
    await t.enterText(
      find.byKey(const ValueKey('import-paste')),
      'Sorry, I cannot read the photo.',
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('import-read')));
    await t.pumpAndSettle();
    expect(find.text(de.schoolImportErrNotJson), findsOneWidget);
    expect(find.text(de.schoolSetupWhoTitle), findsNothing);
    expect(school.timetableSaves, isEmpty);
  });

  testWidgets('assistant proposals are absent from Today and the timetable', (
    t,
  ) async {
    final proposals = FakeProposalsRepository(open: [proposalFrom(_payload)]);
    await pumpApp(
      t,
      overrides: baseOverrides(
        identity: FakeIdentityRepository(current: device()),
      ),
      school: FakeSchoolRepository(),
      proposals: proposals,
    );
    expect(find.byKey(const ValueKey('proposal-prop-1')), findsNothing);
    expect(find.text(de.schoolProposalTitle('Claude')), findsNothing);
    await _openSchedule(t);
    expect(find.byKey(const ValueKey('proposal-prop-1')), findsNothing);
    expect(find.text(de.schoolProposalTitle('Claude')), findsNothing);
    expect(proposals.resolved, isEmpty);
  });

  testWidgets('a subject typed into a cell is created on the spot', (t) async {
    final school = FakeSchoolRepository();
    await pumpApp(
      t,
      overrides: baseOverrides(
        identity: FakeIdentityRepository(current: device()),
      ),
      school: school,
    );
    await _openSchedule(t);
    await t.tap(find.byTooltip(de.schoolEditTimetable));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('cell-1-1')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('cell-subject-search')), 'Phy');
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('cell-create-subject')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('cell-create-subject')));
    await t.pumpAndSettle();
    expect(school.subjectSaves.single.name, 'Phy');
    expect(school.subjectSaves.single.shortName, 'Phy');
    // The new subject is selected; a typed name that exists offers no creation.
    expect(find.byKey(const ValueKey('cell-create-subject')), findsNothing);
    await t.tap(find.text(de.schoolApply));
    await t.pumpAndSettle();
    await t.tap(find.text(de.schoolSaveTimetable));
    await t.pumpAndSettle();
    final cell = school.lessonSets.single.lessons
        .where((l) => l.weekday == 1 && l.periodIndex == 1)
        .single;
    expect(cell.subjectId, 'sub-new-1');
  });

  testWidgets(
    'the first school on its page, then the next step opens the setup',
    (t) async {
      final school = FakeSchoolRepository(
        data: referenceSchoolData(withSchool: false, withTimetable: false),
      );
      final container = await pumpApp(
        t,
        overrides: baseOverrides(
          identity: FakeIdentityRepository(current: device()),
        ),
        school: school,
      );
      await _openSchedule(t);
      // The card leads to the guided setup; the school page stays one tap away.
      expect(find.text(de.schoolSetupWizardCardBody), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('school-setup-page')));
      await t.pumpAndSettle();
      expect(find.text(de.schoolSetupFirstHint), findsOneWidget);
      expect(find.text(de.schoolBellTimes), findsNothing);
      expect(find.text(de.schoolSubjects), findsNothing);
      final create = find.byKey(const ValueKey('school-create'));
      expect(t.widget<FilledButton>(create).onPressed, isNull);
      await t.enterText(find.byType(TextField).first, 'Grundschule Lindenhof');
      await t.pumpAndSettle();
      await t.tap(create);
      await t.pumpAndSettle();
      expect(school.schoolSaves.single.name, 'Grundschule Lindenhof');

      // The school exists: bell times and subjects appear, and the child is a next step.
      expect(find.text(de.schoolNextSteps), findsOneWidget);
      expect(find.text(de.schoolBellTimes), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('next-step-$kidId')));
      await t.pumpAndSettle();
      // The guided setup with the child and the school chosen; by hand, the school's
      // times as they are, and the school year is proposed and written with it.
      expect(find.text(de.schoolSetupWhoTitle), findsOneWidget);
      await _next(t);
      await t.tap(find.byKey(const ValueKey('setup-how-hand')));
      await t.pumpAndSettle();
      await _next(t);
      await _next(t);
      expect(find.text(de.schoolSetupOverviewTitle), findsOneWidget);
      await _next(t);
      final year = schoolYearAround(DateTime.now());
      expect(school.schoolSaves, hasLength(1));
      expect(school.termSaves.single.startsOn, year.from);
      expect(school.termSaves.single.isCurrent, isTrue);
      expect(find.text(de.schoolSaveTimetable), findsOneWidget);
      expect(container.read(selectedWeekProvider), isNotNull);
    },
  );
}
