import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/server/server_providers.dart';
import 'package:wuselwall/core/ui/async_value_view.dart';
import 'package:wuselwall/core/ui/content_width.dart';
import 'package:wuselwall/core/ui/empty_view.dart';
import 'package:wuselwall/core/ui/snackbars.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/identity/ui/guardian_gate.dart';
import 'package:wuselwall/features/school/application/school_providers.dart';
import 'package:wuselwall/features/school/application/timetable_setup_controller.dart';
import 'package:wuselwall/features/school/application/timetable_setup_writer.dart';
import 'package:wuselwall/features/school/domain/school_models.dart';
import 'package:wuselwall/features/school/domain/timetable_setup.dart';
import 'package:wuselwall/features/school/ui/open_timetable_editor.dart';
import 'package:wuselwall/features/school/ui/timetable_editor_page.dart';
import 'package:wuselwall/features/school/ui/timetable_paste_sheet.dart';
import 'package:wuselwall/features/school/ui/timetable_scan.dart';
import 'package:wuselwall/features/school/ui/timetable_setup_overview.dart';
import 'package:wuselwall/features/school/ui/timetable_setup_parts.dart';
import 'package:wuselwall/features/school/ui/timetable_setup_slots.dart';
import 'package:wuselwall/features/school/ui/timetable_setup_subjects.dart';
import 'package:wuselwall/features/settings/application/household_settings_providers.dart';
import 'package:wuselwall/features/settings/domain/household_setting.dart';

/// The guided timetable setup (issue #388, specs/24 "The guided setup"): one step per
/// screen, from the child and the school (which may be new: a kindergarten is a school of
/// its own) over the way in (by hand, a photo or PDF, pasted text) and the day's slots one
/// by one to the new subjects one by one and an overview. Nothing is written before
/// *Übernehmen*. Guardian only (asked before the write; the server decides).
class TimetableSetupPage extends ConsumerStatefulWidget {
  const TimetableSetupPage({this.args = const TimetableSetupArgs(), super.key});

  final TimetableSetupArgs args;

  @override
  ConsumerState<TimetableSetupPage> createState() => _TimetableSetupPageState();
}

class _TimetableSetupPageState extends ConsumerState<TimetableSetupPage> {
  bool _begun = false;

  List<Member> _children(List<Member> members) => [
    for (final m in members)
      if (m.active && m.isChild) m,
  ];

  void _begin(SchoolData data, List<Member> members) {
    if (_begun) return;
    _begun = true;
    final generic = context.l10n.schoolSetupGenericSubject;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(timetableSetupProvider.notifier)
          .begin(
            data,
            widget.args,
            children: [
              for (final c in _children(members))
                (id: c.id, name: c.displayName),
            ],
            genericSubjectName: generic,
          );
    });
  }

  Future<void> _leave() async {
    final state = ref.read(timetableSetupProvider);
    if (state != null && state.writing) return;
    if (state != null && state.dirty && state.done == null) {
      final l10n = context.l10n;
      final discard = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.schoolSetupLeaveTitle),
          content: Text(l10n.schoolSetupLeaveBody),
          // Going on is the main action; throwing the work away is a plain word in the
          // colour of a warning.
          actions: [
            TextButton(
              key: const ValueKey('setup-leave-discard'),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(dialogContext).colorScheme.error,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.schoolImportDiscard),
            ),
            FilledButton(
              key: const ValueKey('setup-leave-stay'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.schoolSetupLeaveStay),
            ),
          ],
        ),
      );
      if (discard != true || !mounted) return;
    }
    if (mounted) _close();
  }

  /// Back to where the setup was opened, or home when nothing is below it (opened by
  /// its address, or after a reload of the web app).
  void _close() => context.canPop() ? context.pop() : context.go(Routes.home);

  void _back() {
    if (!ref.read(timetableSetupProvider.notifier).back()) unawaited(_leave());
  }

  Future<void> _apply(SetupView v) async {
    final wizard = ref.read(timetableSetupProvider.notifier);
    if (v.state.failed != null) {
      await wizard.retry();
      return;
    }
    if (!await ensureGuardian(context, ref) || !mounted) return;
    final draft = v.draft;
    final settings =
        ref.read(householdSettingsProvider).value ?? const <SettingEntry>[];
    final region =
        resolveSetting(settings, 'household.region')?.value as String?;
    await wizard.write(
      SetupWrite(
        plan: v.plan,
        term: v.termToWrite,
        subjects: v.data.subjects,
        newSchool: draft.schoolId == null
            ? NewSchool(
                name: draft.newSchoolName?.trim() ?? '',
                regionCode: region,
                language: Localizations.localeOf(context).languageCode,
              )
            : null,
        classLabel: draft.import?.classLabel,
      ),
    );
  }

  /// After the write: by hand on to the editor for the lessons, an import back to where
  /// the setup was opened.
  void _finish(SetupWizardState state, SetupDone done) {
    final childId = state.draft.childId!;
    ref
      ..invalidate(schoolDataProvider)
      ..invalidate(schoolWeekProvider);
    ref.read(selectedChildIdProvider.notifier).select(childId);
    if (state.draft.isImport) {
      context.showMessage(context.l10n.schoolImportApplied);
      _close();
      return;
    }
    context.pushReplacement(
      Routes.timetableEdit,
      extra: TimetableEditArgs(profileId: childId, termId: done.termId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final data = ref.watch(schoolDataProvider);
    final members = ref.watch(membersProvider);
    final state = ref.watch(timetableSetupProvider);
    // Kept alive for the write: the new school takes the household's region.
    ref
      ..watch(householdSettingsProvider)
      ..listen(timetableSetupProvider, (before, now) {
        final done = now?.done;
        if (now != null && done != null && before?.done == null) {
          _finish(now, done);
        }
      });
    final appBar = AppBar(
      title: Text(l10n.schoolSetupWizardTitle),
      leading: IconButton(
        key: const ValueKey('setup-close'),
        tooltip: l10n.schoolSetupLeave,
        icon: const Icon(Icons.close),
        onPressed: () => unawaited(_leave()),
      ),
    );
    // The wizard's frame once everything is known; until then the loading, the error or
    // the empty state under the same bar.
    final d = data.value;
    final all = members.value;
    final children = all == null ? const <Member>[] : _children(all);
    if (d != null && all != null && children.isNotEmpty) _begin(d, all);
    final Widget page;
    if (d != null && all != null && children.isNotEmpty && state != null) {
      page = _Frame(
        appBar: appBar,
        view: _view(d, state, children, all),
        onBack: _back,
        onApply: _apply,
      );
    } else {
      page = Scaffold(
        appBar: appBar,
        body: ContentWidth(
          child: AsyncValueView(
            value: data,
            onRetry: () => ref.invalidate(schoolDataProvider),
            data: (_) => all != null && children.isEmpty
                ? EmptyView(
                    // A settings flow: no Wusel (specs/25 "Where Wusel never
                    // appears").
                    illustrated: false,
                    message: l10n.schoolImportNoChild,
                  )
                : const Center(child: CircularProgressIndicator()),
          ),
        ),
      );
    }
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: page,
    );
  }

  SetupView _view(
    SchoolData data,
    SetupWizardState state,
    List<Member> children,
    List<Member> members,
  ) {
    final around = ref.watch(selectedWeekProvider);
    final schoolId = state.draft.schoolId;
    final term = schoolId == null
        ? null
        : data.termFor(around, schoolId: schoolId);
    return SetupView(
      data: data,
      state: state,
      plan: planSetup(state.draft, data, termId: term?.id),
      wizard: ref.read(timetableSetupProvider.notifier),
      children: children,
      members: members,
      term: term,
      termToWrite:
          term ??
          proposedTerm(
            context.l10n,
            schoolId: schoolId ?? '',
            around: around,
            // The first term of a school is its current one.
            current: !data.terms.any((t) => t.schoolId == schoolId),
          ),
    );
  }
}

/// The steps of the progress line: the slot screens count as one with their intro.
List<SetupStage> _steps(SetupView v) => [
  SetupStage.who,
  if (!v.state.importGiven) SetupStage.how,
  SetupStage.slotsIntro,
  SetupStage.slotOverview,
  if (v.hasSubjectStep) SetupStage.subject,
  SetupStage.overview,
];

/// The frame every step shares: the progress, the step's title, its body, and Back and
/// Next in the same place.
class _Frame extends StatelessWidget {
  const _Frame({
    required this.appBar,
    required this.view,
    required this.onBack,
    required this.onApply,
  });

  final PreferredSizeWidget appBar;
  final SetupView view;
  final VoidCallback onBack;
  final Future<void> Function(SetupView) onApply;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final v = view;
    final s = v.state;
    final steps = _steps(v);
    final stage = s.stage == SetupStage.slot ? SetupStage.slotsIntro : s.stage;
    final step = steps.indexOf(stage) + 1;
    // Whether this timetable has a step of new subjects is known only once its way in
    // is: until then the line says where we are, not how many there will be.
    final known =
        s.importGiven ||
        (s.stage != SetupStage.who && s.stage != SetupStage.how);
    final stepText = known
        ? l10n.schoolSetupStep(step, steps.length)
        : l10n.schoolSetupStepOpen(step);
    final (title, subtitle, body) = _content(context, v);

    final VoidCallback? next;
    String nextLabel = l10n.schoolSetupNext;
    switch (s.stage) {
      case SetupStage.who:
        next = s.whoComplete ? () => v.wizard.next(v.plan) : null;
      case SetupStage.how:
        next = s.howChosen ? () => v.wizard.next(v.plan) : null;
      case SetupStage.slotsIntro:
        nextLabel = l10n.schoolSetupSlotsFine;
        next = () => v.wizard.next(v.plan);
      case SetupStage.slot:
        next = () => v.wizard.next(v.plan);
      case SetupStage.subject:
        // An existing subject has to be chosen first.
        final subjects = v.plan.resolved.newSubjects;
        final waiting =
            s.subjectAt < subjects.length && subjects[s.subjectAt].pending;
        next = waiting ? null : () => v.wizard.next(v.plan);
      case SetupStage.slotOverview:
        next = v.plan.slotIssues.isEmpty ? () => v.wizard.next(v.plan) : null;
      case SetupStage.overview:
        nextLabel = s.failed != null ? l10n.retry : l10n.schoolImportApply;
        next = s.writing || !canApply(v) ? null : () => unawaited(onApply(v));
    }

    // Back and Next sit in the bottom bar, so a message floats above them instead of
    // covering them.
    return Scaffold(
      appBar: appBar,
      body: ContentWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              label: stepText,
              child: LinearProgressIndicator(
                key: const ValueKey('setup-progress'),
                value: step / steps.length,
              ),
            ),
            Expanded(
              child: ListView(
                key: ValueKey('setup-body-${s.stage.name}'),
                padding: const EdgeInsets.all(Tokens.space4),
                children: [
                  Text(
                    stepText,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: context.ww.ink2,
                    ),
                  ),
                  const SizedBox(height: Tokens.space1),
                  Semantics(
                    header: true,
                    child: Text(title, style: theme.textTheme.headlineSmall),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: Tokens.space1),
                    Text(
                      subtitle,
                      key: const ValueKey('setup-position'),
                      style: theme.textTheme.titleSmall,
                    ),
                  ],
                  const SizedBox(height: Tokens.space4),
                  body,
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: ContentWidth(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Tokens.space4,
              Tokens.space2,
              Tokens.space4,
              Tokens.space4,
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const ValueKey('setup-back'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: s.history.isEmpty || s.writing ? null : onBack,
                    child: Text(l10n.schoolSetupBack),
                  ),
                ),
                const SizedBox(width: Tokens.space3),
                Expanded(
                  child: FilledButton(
                    key: const ValueKey('setup-next'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: next,
                    child: Text(nextLabel, textAlign: TextAlign.center),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The step's title, the line under it (the position among slots or subjects) and its
  /// body.
  (String, String?, Widget) _content(BuildContext context, SetupView v) {
    final l10n = context.l10n;
    final s = v.state;
    switch (s.stage) {
      case SetupStage.who:
        return (l10n.schoolSetupWhoTitle, null, _WhoStep(view: v));
      case SetupStage.how:
        return (l10n.schoolSetupHowTitle, null, _HowStep(view: v));
      case SetupStage.slotsIntro:
        return (l10n.schoolSetupSlotsTitle, null, SlotsIntroStep(view: v));
      case SetupStage.slot:
        final order = slotOrder(v.draft.slots);
        final rank = order.indexOf(s.slotAt);
        if (rank < 0) {
          return (
            l10n.schoolSetupSlotOverviewTitle,
            null,
            SlotOverviewStep(view: v),
          );
        }
        return (
          slotTitle(l10n, v.draft.slots, s.slotAt),
          l10n.schoolSetupSlotPosition(rank + 1, order.length),
          SlotStep(key: ValueKey('setup-slot-${s.slotAt}'), view: v),
        );
      case SetupStage.slotOverview:
        return (
          l10n.schoolSetupSlotOverviewTitle,
          null,
          SlotOverviewStep(view: v),
        );
      case SetupStage.subject:
        final subjects = v.plan.resolved.newSubjects;
        if (s.subjectAt >= subjects.length) {
          return (l10n.schoolSetupOverviewTitle, null, OverviewStep(view: v));
        }
        return (
          l10n.schoolSetupSubjectsTitle,
          l10n.schoolSetupSubjectPosition(s.subjectAt + 1, subjects.length),
          SubjectStep(
            key: ValueKey('setup-subject-${subjects[s.subjectAt].key}'),
            view: v,
            subject: subjects[s.subjectAt],
          ),
        );
      case SetupStage.overview:
        return (l10n.schoolSetupOverviewTitle, null, OverviewStep(view: v));
    }
  }
}

/// Step 1: the child, then the school or kindergarten (or a new one, named here and
/// created only by the write).
class _WhoStep extends StatefulWidget {
  const _WhoStep({required this.view});

  final SetupView view;

  @override
  State<_WhoStep> createState() => _WhoStepState();
}

class _WhoStepState extends State<_WhoStep> {
  late final _name = TextEditingController(
    text: widget.view.draft.newSchoolName ?? '',
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final v = widget.view;
    final draft = v.draft;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.schoolChooseChild, style: theme.textTheme.titleMedium),
        const SizedBox(height: Tokens.space2),
        Wrap(
          spacing: Tokens.space2,
          runSpacing: Tokens.space2,
          children: [
            for (final c in v.children)
              ChoiceChip(
                key: ValueKey('setup-child-${c.id}'),
                label: Text(c.displayName),
                selected: draft.childId == c.id,
                onSelected: (_) => v.wizard.chooseChild(c.id, v.data),
              ),
          ],
        ),
        const SizedBox(height: Tokens.space6),
        Text(l10n.schoolSetupWhichSchool, style: theme.textTheme.titleMedium),
        const SizedBox(height: Tokens.space1),
        Text(
          l10n.schoolSetupOwnTimes,
          style: theme.textTheme.bodyMedium?.copyWith(color: context.ww.ink2),
        ),
        const SizedBox(height: Tokens.space3),
        for (final school in v.data.schools)
          SetupChoiceTile(
            key: ValueKey('setup-school-${school.id}'),
            icon: Icons.school_outlined,
            title: school.name,
            selected: v.state.schoolChosen && draft.schoolId == school.id,
            onTap: () => v.wizard.chooseSchool(school.id, v.data),
          ),
        SetupChoiceTile(
          key: const ValueKey('setup-school-new'),
          icon: Icons.add_home_work_outlined,
          title: l10n.schoolSetupOtherSchool,
          selected: v.state.newSchoolChosen,
          onTap: () {
            final name = v.wizard.chooseNewSchool(v.data);
            if (_name.text != name) _name.text = name;
          },
        ),
        if (v.state.newSchoolChosen) ...[
          const SizedBox(height: Tokens.space2),
          TextField(
            key: const ValueKey('setup-new-school-name'),
            controller: _name,
            autofocus: v.data.schools.isNotEmpty,
            maxLength: 120,
            textCapitalization: TextCapitalization.words,
            onChanged: (text) => v.wizard.nameNewSchool(text, v.data),
            decoration: InputDecoration(
              labelText: l10n.schoolSetupNewSchoolName,
              hintText: l10n.schoolSetupNewSchoolHint,
              helperText: l10n.schoolSetupNewSchoolNote,
              helperMaxLines: 3,
            ),
          ),
        ],
      ],
    );
  }
}

/// Step 2: by hand, a photo or PDF (where the server reads them), or pasted text. Taking
/// one moves on.
class _HowStep extends ConsumerWidget {
  const _HowStep({required this.view});

  final SetupView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final v = view;
    final scan = ref.watch(serverSupportsProvider(featureTimetableScan));
    final way = v.state.way;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SetupChoiceTile(
          key: const ValueKey('setup-how-hand'),
          icon: Icons.edit_calendar_outlined,
          title: l10n.schoolSetupHowHand,
          subtitle: l10n.schoolSetupHowHandHelp,
          selected: way == SetupWay.hand,
          onTap: () => v.wizard.chooseByHand(v.data),
        ),
        SetupChoiceTile(
          key: const ValueKey('setup-how-photo'),
          icon: Icons.document_scanner_outlined,
          title: l10n.schoolSetupHowPhoto,
          // Greyed out, not hidden, where the server cannot read photos (as the menu).
          subtitle: scan
              ? l10n.schoolSetupHowPhotoHelp
              : l10n.schoolImportPhotoUnavailable,
          selected: way == SetupWay.photo,
          onTap: !scan
              ? null
              : () async {
                  final result = await scanTimetable(context, ref);
                  if (result == null) return;
                  v.wizard.chooseImport(
                    result.import,
                    v.data,
                    way: SetupWay.photo,
                    unplaced: result.unplaced,
                  );
                },
        ),
        SetupChoiceTile(
          key: const ValueKey('setup-how-text'),
          icon: Icons.content_paste_outlined,
          title: l10n.schoolImportFromText,
          subtitle: l10n.schoolSetupHowTextHelp,
          selected: way == SetupWay.text,
          onTap: () async {
            final import = await pasteTimetable(context);
            if (import == null) return;
            v.wizard.chooseImport(import, v.data, way: SetupWay.text);
          },
        ),
      ],
    );
  }
}
