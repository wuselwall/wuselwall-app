import 'package:flutter/material.dart';
import 'package:wuselwall/app/theme/palette.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/board/ui/board_format.dart';
import 'package:wuselwall/features/school/application/timetable_setup_controller.dart';
import 'package:wuselwall/features/school/domain/timetable_import.dart';
import 'package:wuselwall/features/school/ui/timetable_preview_grid.dart';
import 'package:wuselwall/features/school/ui/timetable_setup_parts.dart';

/// At most this many places are listed; more are counted.
const _maxPlaces = 4;

/// One subject the sheet has and the household does not (issue #388): what the sheet
/// said and where, then create it (short name, name, colour), take it as an existing
/// subject, or leave it out. A sheet's "X" is proposed as general teaching.
class SubjectStep extends StatefulWidget {
  const SubjectStep({required this.view, required this.subject, super.key});

  final SetupView view;

  /// As the plan sees it now, with the decisions applied.
  final NewSubject subject;

  @override
  State<SubjectStep> createState() => _SubjectStepState();
}

enum _Choice { create, same, skip }

class _SubjectStepState extends State<SubjectStep> {
  late final _short = TextEditingController(text: widget.subject.shortName);
  late final _name = TextEditingController(text: widget.subject.name);

  @override
  void dispose() {
    _short.dispose();
    _name.dispose();
    super.dispose();
  }

  NewSubject get _s => widget.subject;

  _Choice get _choice => _s.skip
      ? _Choice.skip
      : _s.mapToSubjectId != null || _s.pending
      ? _Choice.same
      : _Choice.create;

  /// The decision that keeps what is on screen, with [change] on top.
  SubjectDecision _decision({
    String? tint,
    bool? skip,
    bool? choosing,
    String? Function()? mapTo,
  }) => SubjectDecision(
    shortName: _short.text,
    name: _name.text,
    tint: tint ?? _s.tint,
    iconKey: _s.iconKey,
    skip: skip ?? _s.skip,
    mapToSubjectId: mapTo == null ? _s.mapToSubjectId : mapTo(),
    choosingExisting: choosing ?? _s.pending,
  );

  void _decide(SubjectDecision d) => widget.view.wizard.decide(_s.key, d);

  void _choose(_Choice choice) {
    switch (choice) {
      case _Choice.create:
        _decide(_decision(skip: false, choosing: false, mapTo: () => null));
      case _Choice.same:
        // Nothing is chosen until the parent chooses, but for what the scan took the
        // word for.
        final target = _s.mapToSubjectId ?? _s.suggestedId;
        _decide(_decision(skip: false, choosing: true, mapTo: () => target));
      case _Choice.skip:
        _decide(_decision(skip: true, choosing: false, mapTo: () => null));
    }
  }

  /// "Mo 1., Mi 3." where the sheet has the word, or how often.
  String _where(BuildContext context) {
    final l10n = context.l10n;
    final import = widget.view.draft.import;
    if (import == null) return '';
    final places = [
      for (final l in import.lessons)
        if (foldText(l.subject) == _s.key && !l.isSlotMark) l,
    ];
    if (places.isEmpty) return '';
    if (places.length > _maxPlaces) {
      return l10n.schoolSetupSubjectCount(places.length);
    }
    return [
      for (final l in places)
        l.period != null
            ? l10n.schoolSetupSubjectPlace(
                context.weekdayShort(weekdayDate(l.weekday)),
                l.period!,
              )
            : '${context.weekdayShort(weekdayDate(l.weekday))} '
                  '${context.time(l.starts!)}',
    ].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final v = widget.view;
    final s = _s;
    final subjects = v.data.subjects;
    final choice = _choice;
    final where = _where(context);
    // The colour the write picks when nobody chooses: the least used one.
    final creating = [
      for (final x in v.plan.resolved.newSubjects)
        if (x.willCreate) x.key,
    ];
    final shownTint =
        s.tint ??
        nextSubjectTint(subjects, creating.indexOf(s.key).clamp(0, 1 << 20));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.schoolSetupSubjectWord(s.word),
          key: const ValueKey('setup-subject-word'),
          style: theme.textTheme.titleMedium,
        ),
        if (where.isNotEmpty)
          Text(where, style: TextStyle(color: context.ww.ink2)),
        if (s.isGeneric) ...[
          const SizedBox(height: Tokens.space2),
          SetupNote(text: l10n.schoolSetupSubjectGenericHelp(s.word)),
        ],
        const SizedBox(height: Tokens.space4),
        SetupChoiceTile(
          key: const ValueKey('setup-subject-create'),
          icon: Icons.add_circle_outline,
          title: l10n.schoolSetupSubjectCreate,
          selected: choice == _Choice.create,
          onTap: () => _choose(_Choice.create),
        ),
        if (choice == _Choice.create) ...[
          const SizedBox(height: Tokens.space2),
          TextField(
            key: const ValueKey('setup-subject-short'),
            controller: _short,
            maxLength: 12,
            onChanged: (_) => _decide(_decision()),
            decoration: InputDecoration(labelText: l10n.schoolSubjectShort),
          ),
          TextField(
            key: const ValueKey('setup-subject-name'),
            controller: _name,
            maxLength: 60,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => _decide(_decision()),
            decoration: InputDecoration(labelText: l10n.schoolTermName),
          ),
          Text(l10n.schoolTint, style: theme.textTheme.titleSmall),
          const SizedBox(height: Tokens.space2),
          Wrap(
            spacing: Tokens.space1,
            runSpacing: Tokens.space1,
            children: [
              for (final (i, t) in PaperTints.tints.indexed)
                _TintDot(
                  key: ValueKey('setup-subject-tint-${t.key}'),
                  color: t.of(context.ww.look),
                  label: l10n.extCalColourOption(i + 1),
                  selected: shownTint == t.key,
                  onTap: () => _decide(_decision(tint: t.key)),
                ),
            ],
          ),
          const SizedBox(height: Tokens.space4),
        ],
        // A household without subjects has none to take: the choice is not shown.
        if (subjects.isNotEmpty)
          SetupChoiceTile(
            key: const ValueKey('setup-subject-same'),
            icon: Icons.link,
            title: l10n.schoolSetupSubjectSame,
            subtitle: l10n.schoolSetupSubjectSameHelp,
            selected: choice == _Choice.same,
            onTap: () => _choose(_Choice.same),
          ),
        if (choice == _Choice.same) ...[
          const SizedBox(height: Tokens.space2),
          DropdownButtonFormField<String>(
            key: const ValueKey('setup-subject-target'),
            initialValue: s.mapToSubjectId,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.schoolPickSubject),
            items: [
              for (final x in subjects)
                DropdownMenuItem(
                  value: x.id,
                  child: Text(
                    '${x.name} (${x.shortName})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (id) {
              if (id != null) _decide(_decision(mapTo: () => id));
            },
          ),
          const SizedBox(height: Tokens.space4),
        ],
        SetupChoiceTile(
          key: const ValueKey('setup-subject-skip'),
          icon: Icons.block,
          title: l10n.schoolSetupSubjectSkip,
          subtitle: l10n.schoolSetupSubjectSkipHelp,
          selected: choice == _Choice.skip,
          onTap: () => _choose(_Choice.skip),
        ),
        const SizedBox(height: Tokens.space4),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            key: const ValueKey('setup-subjects-all'),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => v.wizard.goTo((
              stage: SetupStage.overview,
              slot: 0,
              subject: 0,
            ), v.plan),
            child: Text(l10n.schoolSetupSubjectsAll),
          ),
        ),
      ],
    );
  }
}

/// One of the eight paper tints, 48 px to tap, named for screen readers.
class _TintDot extends StatelessWidget {
  const _TintDot({
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? scheme.primary : scheme.outlineVariant,
                  width: selected ? 3 : 1,
                ),
              ),
              child: selected
                  ? Icon(Icons.check, size: 18, color: scheme.onSurface)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
