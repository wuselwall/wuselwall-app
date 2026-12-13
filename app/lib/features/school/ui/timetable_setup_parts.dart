import 'package:flutter/material.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/board/ui/board_format.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/school/application/timetable_setup_controller.dart';
import 'package:wuselwall/features/school/domain/school_models.dart';
import 'package:wuselwall/features/school/domain/slots.dart';
import 'package:wuselwall/features/school/domain/timetable_setup.dart';
import 'package:wuselwall/features/school/ui/timetable_preview_grid.dart';

/// What every screen of the guided timetable setup reads (issue #388).
class SetupView {
  const SetupView({
    required this.data,
    required this.state,
    required this.plan,
    required this.wizard,
    required this.children,
    required this.members,
    required this.term,
    required this.termToWrite,
  });

  final SchoolData data;
  final SetupWizardState state;

  /// What applying the draft would write now.
  final SetupPlan plan;
  final TimetableSetupNotifier wizard;

  /// The household's active children, the only ones a timetable is for.
  final List<Member> children;
  final List<Member> members;

  /// The school's term around the week on screen; null when the setup creates one.
  final TermRecord? term;

  /// The term the timetable lands in: [term], or the proposed school year.
  final TermRecord termToWrite;

  TimetableSetupDraft get draft => state.draft;

  /// The chosen school's name, existing or new.
  String get schoolName {
    final id = draft.schoolId;
    if (id == null) return draft.newSchoolName?.trim() ?? '';
    return data.schools.where((s) => s.id == id).firstOrNull?.name ?? '';
  }

  String nameOf(String? profileId) =>
      members.where((m) => m.id == profileId).firstOrNull?.displayName ?? '';

  bool get hasSubjectStep =>
      draft.isImport && plan.resolved.newSubjects.isNotEmpty;

  /// What the sheet names that the wizard did not take (the child, the school).
  ({String? child, String? school}) get sheetNames => sheetDisagreement(
    draft,
    data,
    [for (final c in children) (id: c.id, name: c.displayName)],
  );
}

/// "The sheet names Paul, you are setting up the timetable for Emma." for a sheet that
/// names another child or school than the one chosen.
List<Widget> sheetNotes(BuildContext context, SetupView v) {
  final l10n = context.l10n;
  final names = v.sheetNames;
  final child = v.draft.childId == null ? '' : v.nameOf(v.draft.childId);
  return [
    if (names.child != null && child.isNotEmpty)
      SetupNote(
        key: const ValueKey('setup-sheet-child'),
        text: l10n.schoolSetupSheetChild(names.child!, child),
        icon: Icons.person_search_outlined,
      ),
    if (names.school != null)
      SetupNote(
        key: const ValueKey('setup-sheet-school'),
        text: l10n.schoolSetupSheetSchool(names.school!, v.schoolName),
        icon: Icons.school_outlined,
      ),
  ];
}

/// A slot's title as a family reads it: "3. Stunde" (by time among the lessons), "Pause"
/// (or the break's own name), a named slot's name.
String slotTitle(AppLocalizations l10n, List<SlotDraft> slots, int position) {
  final slot = slots[position];
  return switch (slot.kind) {
    SlotKind.lesson => l10n.boardPeriod(lessonNumber(slots, position)),
    SlotKind.pause =>
      slot.label.trim().isEmpty ? l10n.boardBreak : slot.label.trim(),
    SlotKind.named =>
      slot.label.trim().isEmpty
          ? l10n.schoolSetupSlotUnnamed
          : slot.label.trim(),
  };
}

/// "Mo, Mi, Fr" for [days] (ISO).
String weekdayList(BuildContext context, Iterable<int> days) => [
  for (final d in days.toList()..sort()) context.weekdayShort(weekdayDate(d)),
].join(', ');

/// What is wrong with the slot at [position], one sentence each.
List<String> slotIssueTexts(
  BuildContext context,
  List<SlotDraft> slots,
  List<SlotIssue> issues,
  int position,
) {
  final l10n = context.l10n;
  final out = <String>[];
  for (final issue in issues) {
    if (issue.kind == SlotIssueKind.tooMany) continue;
    final mine = issue.position == position || issue.other == position;
    if (!mine) continue;
    switch (issue.kind) {
      case SlotIssueKind.endNotAfterStart:
        out.add(l10n.eventEndBeforeStart);
      case SlotIssueKind.overlap:
        final other = issue.position == position
            ? issue.other!
            : issue.position!;
        final s = slots[other];
        out.add(
          l10n.schoolSetupSlotOverlap(
            '${slotTitle(l10n, slots, other)} '
            '(${context.span(s.starts, s.ends)})',
          ),
        );
      case SlotIssueKind.emptyLabel:
        out.add(l10n.schoolSetupSlotNoName);
      case SlotIssueKind.labelTooLong:
        out.add(l10n.schoolInvalid);
      case SlotIssueKind.tooMany:
        break;
    }
  }
  return out;
}

/// One of a few large choices: an icon, a title, an optional line under it; selected
/// with a strong border and a check. At least 56 px tall, the whole card is the target.
class SetupChoiceTile extends StatelessWidget {
  const SetupChoiceTile({
    required this.icon,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool selected;

  /// Null greys the choice out.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onTap != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: Tokens.space2),
      child: Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: Material(
          color: selected ? scheme.secondaryContainer : scheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Tokens.space4,
                  vertical: Tokens.space3,
                ),
                child: Row(
                  children: [
                    Icon(
                      icon,
                      color: enabled
                          ? (selected ? scheme.primary : scheme.onSurface)
                          : scheme.onSurface.withValues(alpha: 0.38),
                    ),
                    const SizedBox(width: Tokens.space3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: enabled
                                      ? null
                                      : scheme.onSurface.withValues(
                                          alpha: 0.38,
                                        ),
                                ),
                          ),
                          if (subtitle != null)
                            Text(
                              subtitle!,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: context.ww.ink2),
                            ),
                        ],
                      ),
                    ),
                    if (selected) ...[
                      const SizedBox(width: Tokens.space2),
                      Icon(Icons.check_circle, color: scheme.primary),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A line with an icon in front: a hint, a warning.
class SetupNote extends StatelessWidget {
  const SetupNote({
    required this.text,
    this.icon = Icons.info_outline,
    this.error = false,
    super.key,
  });

  final String text;
  final IconData icon;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: Tokens.space2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: error ? scheme.error : scheme.primary),
          const SizedBox(width: Tokens.space2),
          Expanded(
            child: Text(
              text,
              style: error ? TextStyle(color: scheme.error) : null,
            ),
          ),
        ],
      ),
    );
  }
}
