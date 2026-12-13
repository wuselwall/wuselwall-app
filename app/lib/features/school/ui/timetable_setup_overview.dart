import 'package:flutter/material.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/board/ui/board_format.dart';
import 'package:wuselwall/features/school/application/timetable_setup_controller.dart';
import 'package:wuselwall/features/school/application/timetable_setup_writer.dart';
import 'package:wuselwall/features/school/domain/school_models.dart';
import 'package:wuselwall/features/school/domain/timetable_import.dart';
import 'package:wuselwall/features/school/domain/timetable_setup.dart';
import 'package:wuselwall/features/school/ui/timetable_preview_grid.dart';
import 'package:wuselwall/features/school/ui/timetable_setup_parts.dart';
import 'package:wuselwall/features/school/ui/timetable_setup_slots.dart';

/// Whether *Übernehmen* has something to write: an import with at least one cell left,
/// or the slots by hand.
bool canApply(SetupView v) {
  if (!v.plan.canWrite) return false;
  if (!v.draft.isImport) return true;
  if (v.plan.resolved.newSubjects.any((x) => x.pending)) return false;
  return v.plan.resolved.lessons.isNotEmpty || v.plan.resolved.care.isNotEmpty;
}

/// The step a failed write stopped at, in the family's words.
String failedStepText(AppLocalizations l10n, SetupStep step) => switch (step) {
  SetupStep.school => l10n.schoolSetupFailedSchool,
  SetupStep.term => l10n.schoolSetupFailedTerm,
  SetupStep.slots => l10n.schoolSetupFailedSlots,
  SetupStep.otherTimetables => l10n.schoolSetupFailedOthers,
  SetupStep.subjects => l10n.schoolSetupFailedSubjects,
  SetupStep.timetable => l10n.schoolSetupFailedTimetable,
  SetupStep.lessons => l10n.schoolSetupFailedLessons,
};

String _warning(AppLocalizations l10n, ImportWarning w) => switch (w.kind) {
  ImportWarningKind.unmatchedTimes => l10n.schoolImportWarnUnmatchedTimes(
    w.count,
  ),
  ImportWarningKind.periodsExtended => l10n.schoolImportWarnPeriodsExtended(
    w.count,
  ),
  ImportWarningKind.periodsDiffer => l10n.schoolImportWarnPeriodsDiffer,
  ImportWarningKind.schoolDiffers => l10n.schoolImportWarnSchoolDiffers(
    w.detail ?? '',
  ),
};

/// Everything that will be written (issue #388, specs/24 "The preview"): who and where,
/// the term, the grid as it will be saved, the subjects, the care rows and every warning,
/// each part with a way back to its step. *Übernehmen* (Next) writes.
class OverviewStep extends StatelessWidget {
  const OverviewStep({required this.view, super.key});

  final SetupView view;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final v = view;
    final s = v.state;
    final draft = v.draft;
    final plan = v.plan;
    final resolved = plan.resolved;
    final import = draft.import;
    final termName = v.termToWrite.name;
    final subjects = resolved.newSubjects;
    final created = [
      for (final x in subjects)
        if (x.willCreate) x,
    ];
    final mapped = [
      for (final x in subjects)
        if (!x.skip && x.mapToSubjectId != null) x,
    ];
    final skipped = [
      for (final x in subjects)
        if (x.skip) x,
    ];
    final byId = {for (final x in v.data.subjects) x.id: x};
    final known = import == null
        ? const <({String word, SubjectRecord subject})>[]
        : recognisedSubjects(resolved, import, v.data.subjects);
    // By hand the grid keeps the lessons the child already has.
    final cells = [
      ...resolved.lessons,
      for (final l in plan.keptLessons)
        if (l.kind == 'lesson' && l.periodIndex != null)
          ResolvedLesson(
            weekday: l.weekday,
            period: l.periodIndex!,
            parity: l.weekParity,
            subjectId: l.subjectId,
            title: l.subjectId == null ? l.title : null,
            room: l.room,
          ),
    ];
    void edit(SetupStage stage) =>
        v.wizard.goTo((stage: stage, slot: 0, subject: 0), plan);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Section(
          title: l10n.schoolSetupWhoTitle,
          editKey: 'who',
          onEdit: s.writing ? null : () => edit(SetupStage.who),
          children: [
            Text(l10n.schoolSetupChild(v.nameOf(draft.childId))),
            Text(
              draft.isNewSchool
                  ? l10n.schoolSetupSchoolNew(v.schoolName)
                  : l10n.schoolsUiSchoolOf(v.schoolName),
              key: const ValueKey('setup-overview-school'),
            ),
            Text(
              v.term == null
                  ? l10n.schoolImportTermNew(termName)
                  : l10n.schoolImportTermExisting(termName),
            ),
          ],
        ),
        _Section(
          title: l10n.schoolSetupSlotOverviewTitle,
          editKey: 'slots',
          onEdit: s.writing ? null : () => edit(SetupStage.slotOverview),
          children: [
            if (import != null)
              Text(
                [
                  l10n.schoolImportLessons(resolved.lessonCount),
                  if (import.classLabel != null)
                    '${l10n.schoolEditorClass} ${import.classLabel}',
                  resolved.weekCycle == 'ab'
                      ? l10n.schoolCycleAb
                      : l10n.schoolCycleWeekly,
                ].join(' · '),
                style: theme.textTheme.bodyLarge,
              )
            else
              Text(l10n.schoolSetupByHandNext),
            const SizedBox(height: Tokens.space2),
            TimetablePreviewGrid(
              periods: plan.periods,
              lessons: cells,
              subjects: v.data.subjects,
              newSubjects: subjects,
            ),
            if (known.isNotEmpty) ...[
              const SizedBox(height: Tokens.space2),
              SetupNote(
                key: const ValueKey('setup-overview-known'),
                icon: Icons.link,
                text: l10n.schoolSetupSubjectsKnown(
                  known
                      .map(
                        (k) => l10n.schoolSetupSubjectMapped(
                          k.word,
                          k.subject.name,
                        ),
                      )
                      .join('; '),
                ),
              ),
            ],
          ],
        ),
        if (subjects.isNotEmpty)
          _Section(
            title: l10n.schoolImportNewSubjects,
            editKey: 'subjects',
            onEdit: s.writing ? null : () => edit(SetupStage.subject),
            children: [
              for (final x in created)
                Text(
                  x.name == x.shortName ? x.name : '${x.name} (${x.shortName})',
                ),
              for (final x in mapped)
                Text(
                  l10n.schoolSetupSubjectMapped(
                    x.word,
                    byId[x.mapToSubjectId]?.name ?? '',
                  ),
                ),
              if (skipped.isNotEmpty)
                Text(
                  l10n.schoolSetupSubjectsLeftOut(
                    skipped.map((x) => x.word).join(', '),
                  ),
                ),
            ],
          ),
        if (resolved.care.isNotEmpty)
          _Section(
            title: l10n.schoolCareRows,
            children: [
              for (final c in resolved.care)
                Text(
                  '${c.title}: ${weekdayList(context, c.days)} · '
                  '${context.span(c.starts, c.ends)}',
                ),
            ],
          ),
        ..._warnings(context),
        if (s.writing) ...[
          const SizedBox(height: Tokens.space2),
          const LinearProgressIndicator(),
          const SizedBox(height: Tokens.space2),
          Text(l10n.schoolSetupWriting),
        ],
        if (s.failed case final failed?) ...[
          const SizedBox(height: Tokens.space2),
          Container(
            key: const ValueKey('setup-failed'),
            padding: const EdgeInsets.all(Tokens.space3),
            decoration: BoxDecoration(
              color: theme.colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  failedStepText(l10n, failed.step),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
                Text(
                  '${failed.failure.message(l10n)} '
                  '${l10n.schoolSetupFailedKept}',
                  style: TextStyle(color: theme.colorScheme.onErrorContainer),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  List<Widget> _warnings(BuildContext context) {
    final l10n = context.l10n;
    final v = view;
    final plan = v.plan;
    final notes = <Widget>[
      if (plan.isImport && plan.current != null && plan.replacedLessons > 0)
        SetupNote(
          icon: Icons.sync_alt,
          text: l10n.schoolImportReplaces(
            v.nameOf(v.draft.childId),
            plan.replacedLessons,
          ),
        ),
      ...sheetNotes(context, v),
      // The school the sheet names is said by the notice above, in the same words.
      for (final w in plan.resolved.warnings)
        if (w.kind != ImportWarningKind.schoolDiffers)
          SetupNote(text: _warning(l10n, w)),
      if (v.draft.unplaced > 0)
        SetupNote(text: l10n.schoolScanWarnUnplaced(v.draft.unplaced)),
      if (v.draft.schoolId != null) ...impactNotes(context, v),
      for (final x in plan.resolved.newSubjects)
        if (x.pending)
          SetupNote(text: l10n.schoolSetupSubjectPick(x.word), error: true),
      if (v.draft.isImport &&
          !canApply(v) &&
          !plan.resolved.newSubjects.any((x) => x.pending))
        SetupNote(text: l10n.schoolSetupNothingToApply, error: true),
    ];
    return notes;
  }
}

/// A part of the overview: its title with "Ändern", then its lines.
class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.children,
    this.editKey,
    this.onEdit,
  });

  final String title;
  final List<Widget> children;
  final String? editKey;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: Tokens.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
              if (editKey != null)
                TextButton(
                  key: ValueKey('setup-edit-$editKey'),
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: onEdit,
                  child: Semantics(
                    label: l10n.schoolSetupEditSection(title),
                    excludeSemantics: true,
                    child: Text(l10n.schoolSetupEdit),
                  ),
                ),
            ],
          ),
          ...children,
        ],
      ),
    );
  }
}
