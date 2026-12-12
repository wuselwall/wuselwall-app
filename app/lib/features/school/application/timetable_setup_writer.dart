import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/error/failure.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/features/school/data/school_repository.dart';
import 'package:wuselwall/features/school/domain/school_models.dart';
import 'package:wuselwall/features/school/domain/timetable_import.dart';
import 'package:wuselwall/features/school/domain/timetable_setup.dart';

/// The steps of writing a timetable setup, in their order (specs/24 "The preview").
enum SetupStep {
  /// A new school.
  school,

  /// The term, when the week has none yet.
  term,

  /// The school's slots.
  slots,

  /// Other timetables of the school, whose lessons follow their renumbered slots.
  otherTimetables,

  /// New subjects, and the sheet's words remembered on existing ones.
  subjects,

  /// The timetable's metadata.
  timetable,

  /// The timetable's grid.
  lessons,
}

/// A school the setup creates. The server gives it the household's time zone and, in a
/// household without subjects, the starter subjects of its region and [language].
@immutable
class NewSchool {
  const NewSchool({required this.name, this.regionCode, this.language});

  final String name;
  final String? regionCode;
  final String? language;
}

/// What a run has written so far. A failed run answers it, and the retry takes it as
/// [SetupWrite.resume], so nothing is created twice.
@immutable
class SetupProgress {
  const SetupProgress({
    this.schoolId,
    this.termId,
    this.slotsWritten = false,
    this.rewritten = const {},
    this.subjectIds = const {},
    this.timetableId,
  });

  final String? schoolId;
  final String? termId;
  final bool slotsWritten;

  /// The other timetables already rewritten.
  final Set<String> rewritten;

  /// The subject each [NewSubject.key] became: created, or found.
  final Map<String, String> subjectIds;
  final String? timetableId;
}

/// One setup to write.
@immutable
class SetupWrite {
  const SetupWrite({
    required this.plan,
    required this.term,
    required this.subjects,
    this.newSchool,
    this.classLabel,
    this.resume = const SetupProgress(),
  });

  final SetupPlan plan;

  /// The term the timetable lands in. An empty id creates it (its school is filled in
  /// when the school is new, too).
  final TermRecord term;

  /// The household's subjects as the plan saw them.
  final List<SubjectRecord> subjects;

  /// Needed when [SetupPlan.schoolId] is null.
  final NewSchool? newSchool;

  /// The class; null keeps the continued timetable's.
  final String? classLabel;
  final SetupProgress resume;
}

sealed class SetupOutcome {
  const SetupOutcome(this.progress);

  /// What exists now: everything after [SetupDone], the steps before the failed one
  /// after [SetupFailed].
  final SetupProgress progress;
}

final class SetupDone extends SetupOutcome {
  const SetupDone(super.progress);

  String get schoolId => progress.schoolId!;
  String get termId => progress.termId!;
  String get timetableId => progress.timetableId!;
}

final class SetupFailed extends SetupOutcome {
  const SetupFailed(this.step, this.failure, super.progress);

  final SetupStep step;
  final Failure failure;
}

class _Stop implements Exception {
  const _Stop(this.step, this.failure);
  final SetupStep step;
  final Failure failure;
}

/// Carries a [SetupPlan] out, each step through the existing school functions with the
/// guardian's own actor: the school when new, the term when missing, the slots, the other
/// timetables that follow them, the subjects, the timetable's metadata, the whole grid.
/// A failure stops at its step and says which; what was written is ordinary data.
class TimetableSetupWriter {
  const TimetableSetupWriter(this._repo);

  final SchoolRepository _repo;

  Future<SetupOutcome> write(
    SetupWrite request, {
    required String? actor,
  }) async {
    final plan = request.plan;
    final resolved = plan.resolved;
    final childId = plan.childId;
    final knownSchool = request.resume.schoolId ?? plan.schoolId;
    var schoolId = knownSchool;
    var termId =
        request.resume.termId ??
        (request.term.id.isEmpty ? null : request.term.id);
    var slotsWritten = request.resume.slotsWritten;
    final rewritten = {...request.resume.rewritten};
    final subjectIds = {...request.resume.subjectIds};
    var timetableId = request.resume.timetableId;

    SetupProgress progress() => SetupProgress(
      schoolId: schoolId,
      termId: termId,
      slotsWritten: slotsWritten,
      rewritten: Set.unmodifiable(rewritten),
      subjectIds: Map.unmodifiable(subjectIds),
      timetableId: timetableId,
    );

    T take<T>(SetupStep step, Result<T> result) => switch (result) {
      Ok<T>(:final value) => value,
      Err<T>(:final failure) => throw _Stop(step, failure),
    };

    try {
      if (childId == null) {
        throw const _Stop(SetupStep.timetable, ValidationFailure());
      }
      var existing = [...request.subjects];

      // 1. The school, when it is new. In a household without subjects the server adds
      //    its starter subjects with it: read them, so the import does not double them.
      final String sid;
      if (knownSchool == null) {
        final school = request.newSchool;
        if (school == null || school.name.trim().isEmpty) {
          throw const _Stop(SetupStep.school, ValidationFailure());
        }
        sid = take(
          SetupStep.school,
          await _repo.saveSchool(
            actor: actor,
            name: school.name.trim(),
            regionCode: school.regionCode,
            language: school.language,
          ),
        );
        schoolId = sid;
        if (existing.isEmpty && resolved.newSubjects.any((s) => s.willCreate)) {
          existing = [...take(SetupStep.school, await _repo.subjects())];
        }
      } else {
        sid = knownSchool;
      }

      // 2. The term, when the week has none yet.
      final term = request.term;
      final knownTerm = termId;
      final String tid;
      if (knownTerm == null) {
        tid = take(
          SetupStep.term,
          await _repo.saveTerm(
            actor: actor,
            term: TermRecord(
              id: '',
              schoolId: sid,
              name: term.name,
              startsOn: term.startsOn,
              endsOn: term.endsOn,
              abAnchorWeek: term.abAnchorWeek,
              isCurrent: term.isCurrent,
            ),
          ),
        );
        termId = tid;
      } else {
        tid = knownTerm;
      }

      // 3. The slots, replaced whole; then the other timetables whose lessons follow.
      if (plan.writesSlots && !slotsWritten) {
        take(
          SetupStep.slots,
          await _repo.setPeriods(
            actor: actor,
            schoolId: sid,
            periods: plan.periods,
          ),
        );
        slotsWritten = true;
      }
      for (final impact in plan.impacts) {
        final lessons = impact.lessons;
        if (lessons == null || rewritten.contains(impact.timetableId)) continue;
        take(
          SetupStep.otherTimetables,
          await _repo.setLessons(
            actor: actor,
            timetableId: impact.timetableId,
            lessons: lessons,
          ),
        );
        rewritten.add(impact.timetableId);
      }

      // 4. The subjects the household does not have yet: taken as an existing one, which
      //    then remembers the sheet's word, or created.
      for (final s in resolved.newSubjects) {
        final subject = existing
            .where((x) => x.id == s.mapToSubjectId)
            .firstOrNull;
        if (s.skip || subject == null) continue;
        final known = {
          foldText(subject.shortName),
          foldText(subject.name),
          for (final a in subject.aliases) foldText(a),
        };
        if (known.contains(foldText(s.word)) || subject.aliases.length >= 20) {
          continue;
        }
        final remembered = SubjectRecord(
          id: subject.id,
          name: subject.name,
          shortName: subject.shortName,
          tint: subject.tint,
          iconKey: subject.iconKey,
          equipmentNote: subject.equipmentNote,
          notableDefault: subject.notableDefault,
          aliases: [...subject.aliases, s.word],
        );
        take(
          SetupStep.subjects,
          await _repo.saveSubject(actor: actor, subject: remembered),
        );
        existing = [
          for (final x in existing) x.id == subject.id ? remembered : x,
        ];
      }
      var picked = 0;
      for (final s in resolved.newSubjects) {
        if (!s.willCreate || subjectIds.containsKey(s.key)) continue;
        // The server keeps a subject's name once per household: the one that has it
        // (a starter subject, another new subject of the same name) is the subject.
        final name = foldText(s.name);
        final have =
            existing.where((x) => foldText(x.name) == name).firstOrNull ??
            (plan.schoolId == null ? findSubject(existing, s.word) : null);
        if (have != null) {
          subjectIds[s.key] = have.id;
          continue;
        }
        final record = SubjectRecord(
          id: '',
          name: s.name,
          shortName: s.shortName,
          tint: s.tint ?? nextSubjectTint(existing, picked++),
          iconKey: s.iconKey,
        );
        final id = take(
          SetupStep.subjects,
          await _repo.saveSubject(actor: actor, subject: record),
        );
        subjectIds[s.key] = id;
        existing.add(
          SubjectRecord(
            id: id,
            name: record.name,
            shortName: record.shortName,
            tint: record.tint,
            iconKey: record.iconKey,
          ),
        );
      }

      // 5. The timetable's metadata, then its whole grid.
      final current = plan.current;
      final continued = !plan.isImport && current != null;
      final ttid = take(
        SetupStep.timetable,
        await _repo.saveTimetable(
          actor: actor,
          timetable: TimetableRecord(
            id: timetableId ?? current?.id ?? '',
            profileId: childId,
            schoolId: sid,
            termId: tid,
            classLabel: request.classLabel ?? current?.classLabel,
            weekCycle: resolved.weekCycle,
            validFrom: continued ? current.validFrom : term.startsOn,
            validTo: continued ? current.validTo : null,
          ),
        ),
      );
      timetableId = ttid;
      final lessons = <LessonRecord>[
        ...plan.keptLessons,
        for (final l in resolved.lessons)
          if (l.subjectId != null ||
              subjectIds.containsKey(l.newSubjectKey) ||
              l.isNamedSlot)
            LessonRecord(
              id: '',
              timetableId: ttid,
              weekday: l.weekday,
              periodIndex: l.period,
              subjectId: l.subjectId ?? subjectIds[l.newSubjectKey],
              title: l.isNamedSlot ? l.title : null,
              teacher: l.teacher,
              room: l.room,
              weekParity: l.parity,
            ),
        for (final c in resolved.care)
          for (final day in c.days.toList()..sort())
            LessonRecord(
              id: '',
              timetableId: ttid,
              weekday: day,
              kind: 'care',
              title: c.title,
              startsAt: c.starts,
              endsAt: c.ends,
            ),
      ];
      take(
        SetupStep.lessons,
        await _repo.setLessons(
          actor: actor,
          timetableId: ttid,
          lessons: lessons,
        ),
      );
      return SetupDone(progress());
    } on _Stop catch (stop) {
      return SetupFailed(stop.step, stop.failure, progress());
    }
  }
}

final timetableSetupWriterProvider = Provider<TimetableSetupWriter>(
  (ref) => TimetableSetupWriter(ref.watch(schoolRepositoryProvider)),
);
