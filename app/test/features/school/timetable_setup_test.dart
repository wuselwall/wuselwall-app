import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/core/error/failure.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/features/school/application/timetable_setup_writer.dart';
import 'package:wuselwall/features/school/domain/school_models.dart';
import 'package:wuselwall/features/school/domain/slots.dart';
import 'package:wuselwall/features/school/domain/timetable_import.dart';
import 'package:wuselwall/features/school/domain/timetable_setup.dart';

import '../../support/fake_school.dart';

TimeOfDay t(int h, int m) => TimeOfDay(hour: h, minute: m);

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

final _newTerm = TermRecord(
  id: '',
  schoolId: '',
  name: 'Schuljahr 2026/27',
  startsOn: DateTime(2026, 8),
  endsOn: DateTime(2027, 7, 31),
  isCurrent: true,
);

/// Fails the slots once.
class _FailingSlots extends FakeSchoolRepository {
  bool fail = true;

  @override
  Future<Result<void>> setPeriods({
    required String? actor,
    required String schoolId,
    required List<PeriodRecord> periods,
  }) async {
    if (fail) return const Err(NetworkFailure());
    return super.setPeriods(actor: actor, schoolId: schoolId, periods: periods);
  }
}

void main() {
  final data = referenceSchoolData();
  final kid = data.timetables.single.profileId;
  final term = data.terms.single;

  group('the draft', () {
    test(
      'by hand at an existing school: its slots; a new school: the template',
      () {
        final draft = TimetableSetupDraft.start(
          data,
          childId: kid,
          schoolId: 'school-1',
        );
        expect(draft.isImport, isFalse);
        expect(draft.slots.where((s) => s.isLesson), hasLength(3));
        expect(draft.slotsEdited, isFalse);

        final fresh = draft.withNewSchool('Kindergarten Sonnenhof', data);
        expect(fresh.isNewSchool, isTrue);
        expect(fresh.newSchoolName, 'Kindergarten Sonnenhof');
        expect(fresh.slots, defaultSlots());
        // Typing the name on keeps edited slots.
        final edited = fresh.withSlotAdded(
          nextSlot(fresh.slots, SlotKind.named, label: 'Verabschiedung'),
        );
        expect(edited.slotsEdited, isTrue);
        expect(edited.withNewSchool('Kindergarten', data).slots, edited.slots);
        expect(edited.withSchool('school-1', data).slots, draft.slots);
      },
    );

    test('slots and decisions change by copy', () {
      var draft = TimetableSetupDraft.start(data, childId: kid);
      final first = draft.slots.first;
      draft = draft.withSlotAt(0, first.copyWith(starts: t(7, 50)));
      expect(draft.slots.first.starts, t(7, 50));
      expect(draft.withoutSlotAt(0).slots, hasLength(draft.slots.length - 1));
      draft = draft
          .withDecision('x', const SubjectDecision(name: 'Unterricht'))
          .withDecision('wk', const SubjectDecision.skipped());
      expect(draft.decisions.keys, ['x', 'wk']);
      expect(draft.withDecision('x', null).decisions.keys, ['wk']);
      expect(draft.withChild('other', data).slots, draft.slots);
    });

    test('an import brings its slots; back to by hand starts over', () {
      final import = parseTimetableImport(_kindergarten);
      final draft = const TimetableSetupDraft(newSchoolName: 'Kindergarten')
          .withChild(kid, data)
          .withImport(import, data, unplaced: 2);
      expect(draft.unplaced, 2);
      expect(draft.slots.where((s) => s.isNamed).map((s) => s.label), [
        'Ankunft',
        'Verabschiedung',
      ]);
      final manual = draft.withImport(null, data);
      expect(manual.slots, defaultSlots());
      expect(manual.unplaced, 0);
    });
  });

  group('the plan', () {
    test('by hand: only the named slots\' cells, the grid is kept', () {
      var draft = TimetableSetupDraft.start(
        data,
        childId: kid,
        schoolId: 'school-1',
      );
      draft = draft.withSlotAdded(
        SlotDraft.named(
          label: 'Mittagstisch',
          starts: t(12, 0),
          ends: t(13, 0),
          weekdays: const {1, 4},
        ),
      );
      final plan = planSetup(draft, data, termId: term.id);
      expect(plan.canWrite, isTrue);
      expect(plan.isImport, isFalse);
      expect(plan.current?.id, 'tt-kid');
      expect(plan.keptLessons, hasLength(15));
      expect(
        plan.resolved.lessons.map((l) => '${l.weekday}/${l.period}:${l.title}'),
        ['1/15:Mittagstisch', '4/15:Mittagstisch'],
      );
      expect(plan.resolved.newSubjects, isEmpty);
      expect(plan.writesSlots, isTrue);
      expect(plan.periods.last.index, 15);
      expect(plan.impacts, isEmpty);

      // Nothing changed: nothing to write for the slots.
      final same = planSetup(
        TimetableSetupDraft.start(data, childId: kid, schoolId: 'school-1'),
        data,
        termId: term.id,
      );
      expect(same.writesSlots, isFalse);
      expect(same.resolved.lessons, isEmpty);
    });

    test('by hand: lessons follow a slot that got another number', () {
      var draft = TimetableSetupDraft.start(
        data,
        childId: kid,
        schoolId: 'school-1',
      );
      // An early lesson before the first: every lesson counts one higher.
      draft = draft.withSlotAdded(
        SlotDraft.lesson(starts: t(7, 10), ends: t(7, 55)),
      );
      final plan = planSetup(draft, data, termId: term.id);
      expect(plan.keptLessons.map((l) => l.periodIndex).toSet(), {2, 3, 4});
      expect(
        plan.keptLessons.firstWhere((l) => l.subjectId == 'sub-ma').periodIndex,
        2,
      );
    });

    test('another child\'s timetable at the school is named as an impact', () {
      final other = TimetableRecord(
        id: 'tt-other',
        profileId: 'sibling',
        schoolId: 'school-1',
        termId: 'term-1',
        weekCycle: 'weekly',
        validFrom: _epoch,
      );
      final both = SchoolData(
        schools: data.schools,
        periods: data.periods,
        terms: data.terms,
        subjects: data.subjects,
        timetables: [...data.timetables, other],
        lessons: [
          ...data.lessons,
          const LessonRecord(
            id: 'o1',
            timetableId: 'tt-other',
            weekday: 1,
            periodIndex: 1,
            subjectId: 'sub-ma',
          ),
          const LessonRecord(
            id: 'o2',
            timetableId: 'tt-other',
            weekday: 1,
            periodIndex: 3,
            subjectId: 'sub-sp',
          ),
        ],
        exceptions: const [],
        holidays: const [],
      );
      final start = TimetableSetupDraft.start(
        both,
        childId: kid,
        schoolId: 'school-1',
      );
      // The third lesson goes, an early one comes.
      final slots = [
        SlotDraft.lesson(starts: t(7, 10), ends: t(7, 55)),
        for (final s in start.slots)
          if (s.starts != t(9, 55)) s,
      ];
      final plan = planSetup(start.withSlots(slots), both, termId: term.id);
      final impact = plan.impacts.single;
      expect(impact.timetableId, 'tt-other');
      expect(impact.profileId, 'sibling');
      expect([impact.moved, impact.lost], [1, 1]);
      expect(plan.movedLessons, 1);
      expect(plan.lostLessons, 1);
      // Mathe follows its slot to 2; Sport's slot is gone and another slot took its
      // index: it is left out rather than shown in that slot's cell.
      expect(impact.lessons!.map((l) => l.periodIndex), [2]);
    });

    test('invalid slots keep the plan from being written', () {
      final draft = TimetableSetupDraft.start(data, childId: kid).withSlotAdded(
        SlotDraft.named(label: '', starts: t(14, 0), ends: t(14, 30)),
      );
      final plan = planSetup(draft, data);
      expect(plan.slotIssues.single.kind, SlotIssueKind.emptyLabel);
      expect(plan.canWrite, isFalse);
      expect(
        planSetup(const TimetableSetupDraft(), data).canWrite,
        isFalse,
        reason: 'no child',
      );
    });
  });

  group('the writer', () {
    test(
      'a new school from a scan: school, term, slots, subjects, grid',
      () async {
        final repo = FakeSchoolRepository();
        final import = parseTimetableImport(_kindergarten);
        final draft =
            TimetableSetupDraft.start(repo.data, childId: kid, import: import)
                .withNewSchool('Kindergarten Sonnenhof', repo.data)
                .withDecision(
                  'x',
                  const SubjectDecision(shortName: 'U', name: 'Unterricht'),
                )
                .withDecision('turnen', const SubjectDecision.mapTo('sub-sp'));
        final plan = planSetup(draft, repo.data);
        expect(plan.schoolId, isNull);
        expect(plan.writesSlots, isTrue);

        final outcome = await TimetableSetupWriter(repo).write(
          SetupWrite(
            plan: plan,
            term: _newTerm,
            subjects: repo.data.subjects,
            newSchool: const NewSchool(
              name: 'Kindergarten Sonnenhof',
              regionCode: 'CH-ZH',
              language: 'de',
            ),
            classLabel: import.classLabel,
          ),
          actor: 'parent',
        );
        expect(outcome, isA<SetupDone>());
        final done = outcome as SetupDone;
        expect(repo.schoolSaves.single.name, 'Kindergarten Sonnenhof');
        expect(repo.schoolSaves.single.regionCode, 'CH-ZH');
        expect(repo.termSaves.single.schoolId, done.schoolId);
        expect(repo.periodSets.single.map((p) => '${p.kind}:${p.index}'), [
          'lesson:15',
          'lesson:1',
          'break:1',
          'lesson:2',
          'lesson:14',
        ]);
        // Sport remembers "Turnen"; "Unterricht" is created under its edited names.
        expect(
          repo.subjectSaves.map(
            (s) => '${s.id}|${s.shortName}|${s.name}|${s.aliases}',
          ),
          ['sub-sp|Sp|Sport|[Turnen]', '|U|Unterricht|[]'],
        );
        final meta = repo.timetableSaves.single;
        expect(
          [
            meta.id,
            meta.profileId,
            meta.schoolId,
            meta.termId,
            meta.classLabel,
          ],
          ['', kid, done.schoolId, done.termId, 'Kiga 2'],
        );
        final grid = repo.lessonSets.single.lessons;
        expect(
          grid.map(
            (l) => '${l.weekday}/${l.periodIndex}:${l.title ?? l.subjectId}',
          ),
          [
            '1/1:${done.progress.subjectIds['x']}',
            '1/2:sub-ma',
            '2/1:sub-sp',
            '1/15:Ankunft',
            '2/15:Ankunft',
            '1/14:Verabschiedung',
          ],
        );
        // A named slot's cell is what the server takes: a title, no subject, a lesson.
        final cell = grid[3].toJson();
        expect(cell['subject_id'], isNull);
        expect(cell['kind'], 'lesson');
        expect(cell['title'], 'Ankunft');
        expect(repo.actors.toSet(), {'parent'});
      },
    );

    test(
      'by hand at an existing school keeps the timetable and its validity',
      () async {
        final repo = FakeSchoolRepository();
        final draft =
            TimetableSetupDraft.start(
              repo.data,
              childId: kid,
              schoolId: 'school-1',
            ).withSlotAdded(
              SlotDraft.named(
                label: 'Mittagstisch',
                starts: t(12, 0),
                ends: t(13, 0),
                weekdays: const {2},
              ),
            );
        final plan = planSetup(draft, repo.data, termId: term.id);
        final outcome = await TimetableSetupWriter(repo).write(
          SetupWrite(plan: plan, term: term, subjects: repo.data.subjects),
          actor: 'parent',
        );
        expect(outcome, isA<SetupDone>());
        expect(repo.schoolSaves, isEmpty);
        expect(repo.termSaves, isEmpty);
        expect(repo.subjectSaves, isEmpty);
        expect(repo.periodSets.single, hasLength(data.periods.length + 1));
        expect(repo.timetableSaves.single.id, 'tt-kid');
        expect(repo.timetableSaves.single.classLabel, plan.current!.classLabel);
        expect(repo.timetableSaves.single.validFrom, plan.current!.validFrom);
        final grid = repo.lessonSets.single.lessons;
        expect(grid, hasLength(16));
        expect(grid.last.title, 'Mittagstisch');
        expect(grid.last.periodIndex, 15);
      },
    );

    test(
      'a failure names its step, and the retry creates nothing twice',
      () async {
        final repo = _FailingSlots();
        final import = parseTimetableImport(_kindergarten);
        final draft = TimetableSetupDraft.start(
          repo.data,
          childId: kid,
          import: import,
        ).withNewSchool('Kindergarten', repo.data);
        final request = SetupWrite(
          plan: planSetup(draft, repo.data),
          term: _newTerm,
          subjects: repo.data.subjects,
          newSchool: const NewSchool(name: 'Kindergarten'),
        );
        final writer = TimetableSetupWriter(repo);
        final failed = await writer.write(request, actor: 'parent');
        expect(failed, isA<SetupFailed>());
        failed as SetupFailed;
        expect(failed.step, SetupStep.slots);
        expect(failed.failure, isA<NetworkFailure>());
        expect(failed.progress.schoolId, isNotNull);
        expect(failed.progress.termId, isNotNull);
        expect(failed.progress.timetableId, isNull);
        expect(repo.lessonSets, isEmpty);

        repo.fail = false;
        final done = await writer.write(
          SetupWrite(
            plan: request.plan,
            term: request.term,
            subjects: request.subjects,
            newSchool: request.newSchool,
            resume: failed.progress,
          ),
          actor: 'parent',
        );
        expect(done, isA<SetupDone>());
        expect(repo.schoolSaves, hasLength(1));
        expect(repo.termSaves, hasLength(1));
        expect(repo.periodSets, hasLength(1));
        expect(repo.lessonSets, hasLength(1));
      },
    );

    test('a new school without a name stops at the school', () async {
      final repo = FakeSchoolRepository();
      final plan = planSetup(
        TimetableSetupDraft.start(repo.data, childId: kid),
        repo.data,
      );
      final outcome = await TimetableSetupWriter(repo).write(
        SetupWrite(plan: plan, term: _newTerm, subjects: const []),
        actor: 'parent',
      );
      expect((outcome as SetupFailed).step, SetupStep.school);
      expect(outcome.failure, isA<ValidationFailure>());
      expect(repo.schoolSaves, isEmpty);
    });

    test('a new subject named like an existing one is that subject', () async {
      final repo = FakeSchoolRepository();
      final import = parseTimetableImport(
        '{"lessons":[{"day":1,"period":1,"subject":"Bewegung"}]}',
      );
      final draft = TimetableSetupDraft.start(
        repo.data,
        childId: kid,
        schoolId: 'school-1',
        import: import,
      ).withDecision('bewegung', const SubjectDecision(name: 'sport'));
      final outcome = await TimetableSetupWriter(repo).write(
        SetupWrite(
          plan: planSetup(draft, repo.data, termId: term.id),
          term: term,
          subjects: repo.data.subjects,
        ),
        actor: 'parent',
      );
      expect(outcome, isA<SetupDone>());
      expect(repo.subjectSaves, isEmpty);
      expect(repo.lessonSets.single.lessons.single.subjectId, 'sub-sp');
      expect(repo.periodSets, isEmpty, reason: 'the slots did not change');
    });
  });
}

final _epoch = DateTime(2026, 8);
