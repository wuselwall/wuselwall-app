import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/time_wheel.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/board/ui/board_format.dart';
import 'package:wuselwall/features/school/application/timetable_setup_controller.dart';
import 'package:wuselwall/features/school/domain/slots.dart';
import 'package:wuselwall/features/school/ui/timetable_preview_grid.dart';
import 'package:wuselwall/features/school/ui/timetable_setup_parts.dart';

/// The slots' intro (issue #388): what a slot is, where the proposed ones came from, and
/// the whole proposal at a glance. "Passt so" (Next) goes to the overview, "Einzeln
/// durchgehen" to the first slot.
class SlotsIntroStep extends StatelessWidget {
  const SlotsIntroStep({required this.view, super.key});

  final SetupView view;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final v = view;
    final draft = v.draft;
    final import = draft.import;
    final schoolHasSlots =
        draft.schoolId != null &&
        v.data.periods.any((p) => p.schoolId == draft.schoolId);
    final sheetHasTimes =
        import != null &&
        (import.periods.isNotEmpty ||
            import.slots.any((s) => s.starts != null));
    final source = schoolHasSlots
        ? l10n.schoolSetupSlotsFromSchool(v.schoolName)
        : sheetHasTimes
        ? l10n.schoolSetupSlotsFromSheet
        : l10n.schoolSetupSlotsFromTemplate;
    final slots = draft.slots;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.schoolSetupSlotsIntro),
        const SizedBox(height: Tokens.space3),
        SetupNote(text: source, icon: Icons.schedule),
        if (draft.schoolId != null)
          SetupNote(
            text: l10n.schoolSetupSlotsShared(v.schoolName),
            icon: Icons.groups_outlined,
          ),
        const SizedBox(height: Tokens.space2),
        ...sheetNotes(context, v),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Tokens.space2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final p in slotOrder(slots))
                  _SlotLine(
                    key: ValueKey('setup-intro-slot-$p'),
                    title: slotTitle(l10n, slots, p),
                    slot: slots[p],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Tokens.space4),
        OutlinedButton.icon(
          key: const ValueKey('setup-slots-walk'),
          style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: slots.isEmpty ? null : v.wizard.walkSlots,
          icon: const Icon(Icons.format_list_numbered),
          label: Text(l10n.schoolSetupSlotsWalk),
        ),
      ],
    );
  }
}

/// One read-only line of the day, in columns that line up from one line to the next: the
/// times (a fixed width, figures of one width), the title in bold, and under it a named
/// slot's days. At enlarged text the times sit over the title instead of beside it.
class _SlotLine extends StatelessWidget {
  const _SlotLine({required this.title, required this.slot, super.key});

  final String title;
  final SlotDraft slot;

  @override
  Widget build(BuildContext context) {
    final ink2 = context.ww.ink2;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final times = Text(
      context.span(slot.starts, slot.ends),
      style: TextStyle(
        color: ink2,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    final what = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: slot.isBreak
              ? TextStyle(color: ink2)
              : const TextStyle(fontWeight: FontWeight.w600),
        ),
        if (slot.isNamed)
          Text(
            weekdayList(context, slot.weekdays),
            style: TextStyle(color: ink2),
          ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Tokens.space4,
        vertical: Tokens.space1,
      ),
      child: scale > 1.3
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [times, what],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 104 * scale, child: times),
                const SizedBox(width: Tokens.space3),
                Expanded(child: what),
              ],
            ),
    );
  }
}

/// One slot on its own screen: what it is (lesson, break, named time), a named time's
/// name and days, its start and end on the time wheel, what is wrong with it, and remove;
/// the last slot of the day also adds another.
class SlotStep extends StatefulWidget {
  const SlotStep({required this.view, super.key});

  final SetupView view;

  @override
  State<SlotStep> createState() => _SlotStepState();
}

class _SlotStepState extends State<SlotStep> {
  late final _name = TextEditingController(text: _slot.label);

  int get _position => widget.view.state.slotAt;
  SlotDraft get _slot => widget.view.draft.slots[_position];

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _set(SlotDraft slot) => widget.view.wizard.setSlot(_position, slot);

  void _kind(SlotKind kind) {
    final slot = _slot;
    if (slot.kind == kind) return;
    // A lesson has no name; a named time starts without one, so the field asks for it.
    final label = kind == SlotKind.lesson || slot.isLesson ? '' : slot.label;
    _name.text = label;
    _set(slot.copyWith(kind: kind, label: label));
  }

  void _label(String text) => _set(_slot.copyWith(label: text));

  Future<void> _time({required bool start}) async {
    final l10n = context.l10n;
    final slot = _slot;
    final picked = await showTimeWheel(
      context,
      initial: start ? slot.starts : slot.ends,
      title: start ? l10n.schoolStart : l10n.schoolEnd,
    );
    if (picked == null || !mounted) return;
    final now = _slot;
    if (start) {
      // The slot keeps its length when its start moves.
      final length = now.endMinutes - now.startMinutes;
      final end = minutesOf(picked) + (length > 0 ? length : 0);
      _set(
        now.copyWith(
          starts: picked,
          ends: length > 0 && end < 24 * 60
              ? TimeOfDay(hour: end ~/ 60, minute: end % 60)
              : null,
        ),
      );
    } else {
      _set(now.copyWith(ends: picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final v = widget.view;
    final slots = v.draft.slots;
    final slot = _slot;
    final order = slotOrder(slots);
    final last = order.isNotEmpty && order.last == _position;
    final problems = slotIssueTexts(
      context,
      slots,
      v.plan.slotIssues,
      _position,
    );
    final tooMany = v.plan.slotIssues.any(
      (i) => i.kind == SlotIssueKind.tooMany,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The times first: on a phone they are what a family comes to change, and
        // the kind and the name follow below.
        Row(
          children: [
            Expanded(
              child: _TimeButton(
                key: const ValueKey('setup-slot-start'),
                label: l10n.schoolStart,
                time: slot.starts,
                onTap: () => _time(start: true),
              ),
            ),
            const SizedBox(width: Tokens.space3),
            Expanded(
              child: _TimeButton(
                key: const ValueKey('setup-slot-end'),
                label: l10n.schoolEnd,
                time: slot.ends,
                onTap: () => _time(start: false),
              ),
            ),
          ],
        ),
        const SizedBox(height: Tokens.space3),
        for (final text in problems) SetupNote(text: text, error: true),
        if (tooMany)
          SetupNote(text: l10n.schoolSlotsTooMany(maxSlotIndex), error: true),
        const SizedBox(height: Tokens.space2),
        Text(l10n.schoolSetupKind, style: theme.textTheme.titleMedium),
        const SizedBox(height: Tokens.space2),
        SetupChoiceTile(
          key: const ValueKey('setup-kind-lesson'),
          icon: Icons.menu_book_outlined,
          title: l10n.schoolSetupKindLesson,
          subtitle: l10n.schoolSetupKindLessonHelp,
          selected: slot.isLesson,
          onTap: () => _kind(SlotKind.lesson),
        ),
        SetupChoiceTile(
          key: const ValueKey('setup-kind-break'),
          icon: Icons.free_breakfast_outlined,
          title: l10n.boardBreak,
          subtitle: l10n.schoolSetupKindBreakHelp,
          selected: slot.isBreak,
          onTap: () => _kind(SlotKind.pause),
        ),
        SetupChoiceTile(
          key: const ValueKey('setup-kind-named'),
          icon: Icons.label_outline,
          title: l10n.schoolSetupKindNamed,
          subtitle: l10n.schoolSetupKindNamedHelp,
          selected: slot.isNamed,
          onTap: () => _kind(SlotKind.named),
        ),
        if (slot.isBreak) ...[
          const SizedBox(height: Tokens.space3),
          // A break may carry a name of its own ("Znüni"); without one it is "Pause".
          TextField(
            key: const ValueKey('setup-slot-name'),
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: [LengthLimitingTextInputFormatter(maxSlotLabel)],
            onChanged: _label,
            decoration: InputDecoration(labelText: l10n.schoolSetupBreakName),
          ),
        ],
        if (slot.isNamed) ...[
          const SizedBox(height: Tokens.space3),
          TextField(
            key: const ValueKey('setup-slot-name'),
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: [LengthLimitingTextInputFormatter(maxSlotLabel)],
            onChanged: _label,
            decoration: InputDecoration(
              labelText: l10n.schoolSlotName,
              hintText: l10n.schoolSlotNameHint,
            ),
          ),
          const SizedBox(height: Tokens.space2),
          Wrap(
            spacing: Tokens.space2,
            runSpacing: Tokens.space2,
            children: [
              for (final (i, name) in [
                l10n.schoolSlotArrival,
                l10n.schoolSlotPickup,
                l10n.schoolSlotDropOff,
                l10n.schoolSlotLunch,
              ].indexed)
                ActionChip(
                  key: ValueKey('setup-slot-suggestion-$i'),
                  label: Text(name),
                  onPressed: () {
                    _name.text = name;
                    _label(name);
                  },
                ),
            ],
          ),
          const SizedBox(height: Tokens.space4),
          Text(l10n.schoolSetupSlotDays, style: theme.textTheme.titleMedium),
          const SizedBox(height: Tokens.space2),
          Wrap(
            spacing: Tokens.space2,
            runSpacing: Tokens.space2,
            children: [
              for (var d = 1; d <= 7; d++)
                FilterChip(
                  key: ValueKey('setup-slot-day-$d'),
                  label: Text(context.weekdayShort(weekdayDate(d))),
                  tooltip: context.weekdayLong(weekdayDate(d)),
                  selected: slot.weekdays.contains(d),
                  onSelected: (on) => _set(
                    slot.copyWith(
                      weekdays: on
                          ? {...slot.weekdays, d}
                          : ({...slot.weekdays}..remove(d)),
                    ),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: Tokens.space4),
        Wrap(
          spacing: Tokens.space2,
          runSpacing: Tokens.space2,
          children: [
            TextButton.icon(
              key: const ValueKey('setup-slot-remove'),
              style: TextButton.styleFrom(
                foregroundColor: scheme.error,
                minimumSize: const Size(48, 48),
              ),
              onPressed: () => v.wizard.removeSlot(_position),
              icon: const Icon(Icons.delete_outline),
              label: Text(l10n.schoolSetupSlotRemove),
            ),
            if (last)
              OutlinedButton.icon(
                key: const ValueKey('setup-slot-add'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                onPressed: v.wizard.addSlot,
                icon: const Icon(Icons.add),
                label: Text(l10n.schoolSetupSlotAdd),
              ),
          ],
        ),
      ],
    );
  }
}

/// A large tappable time: its label over the time, opening the time wheel.
class _TimeButton extends StatelessWidget {
  const _TimeButton({
    required this.label,
    required this.time,
    required this.onTap,
    super.key,
  });

  final String label;
  final TimeOfDay time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // The button's own meaning is replaced by one sentence ("Beginn 8:15"), so the tap
    // is given again to it.
    return Semantics(
      button: true,
      label: '$label ${context.time(time)}',
      excludeSemantics: true,
      onTap: onTap,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(120, 72),
          padding: const EdgeInsets.symmetric(
            horizontal: Tokens.space4,
            vertical: Tokens.space2,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: theme.textTheme.labelMedium),
            Text(context.time(time), style: theme.textTheme.headlineSmall),
          ],
        ),
      ),
    );
  }
}

/// The whole day, read-only, by time: a tap opens that slot's screen. Issues are marked;
/// Next waits until there are none. For an existing school, what the change does to the
/// other children's timetables.
class SlotOverviewStep extends StatelessWidget {
  const SlotOverviewStep({required this.view, super.key});

  final SetupView view;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final v = view;
    final slots = v.draft.slots;
    final issues = v.plan.slotIssues;
    final tooMany = issues.any((i) => i.kind == SlotIssueKind.tooMany);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.schoolSetupSlotOverviewHelp),
        const SizedBox(height: Tokens.space3),
        if (issues.isNotEmpty)
          SetupNote(
            text: l10n.schoolSetupFixSlots,
            icon: Icons.error_outline,
            error: true,
          ),
        if (tooMany)
          SetupNote(text: l10n.schoolSlotsTooMany(maxSlotIndex), error: true),
        for (final (rank, p) in slotOrder(slots).indexed)
          Builder(
            builder: (context) {
              final slot = slots[p];
              final problems = slotIssueTexts(context, slots, issues, p);
              final title = slotTitle(l10n, slots, p);
              final times = context.span(slot.starts, slot.ends);
              return Card(
                key: ValueKey('setup-slot-row-$rank'),
                margin: const EdgeInsets.only(bottom: Tokens.space2),
                shape: problems.isEmpty
                    ? null
                    : RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: scheme.error, width: 2),
                      ),
                child: ListTile(
                  minTileHeight: 56,
                  leading: Icon(switch (slot.kind) {
                    SlotKind.lesson => Icons.menu_book_outlined,
                    SlotKind.pause => Icons.free_breakfast_outlined,
                    SlotKind.named => Icons.label_outline,
                  }),
                  title: Text(title),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        slot.isNamed
                            ? '$times · ${weekdayList(context, slot.weekdays)}'
                            : times,
                      ),
                      for (final text in problems)
                        Text(text, style: TextStyle(color: scheme.error)),
                    ],
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => v.wizard.goTo((
                    stage: SetupStage.slot,
                    slot: p,
                    subject: 0,
                  ), v.plan),
                ),
              );
            },
          ),
        const SizedBox(height: Tokens.space2),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            key: const ValueKey('setup-slots-add'),
            style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: v.wizard.addSlot,
            icon: const Icon(Icons.add),
            label: Text(l10n.schoolSetupSlotAdd),
          ),
        ),
        if (v.draft.schoolId != null) ...[
          const SizedBox(height: Tokens.space4),
          SetupNote(
            text: l10n.schoolSetupSlotsShared(v.schoolName),
            icon: Icons.groups_outlined,
          ),
          ...impactNotes(context, v),
        ],
      ],
    );
  }
}

/// What the new slots do to the other children's timetables at the school.
List<Widget> impactNotes(BuildContext context, SetupView v) {
  final l10n = context.l10n;
  return [
    for (final impact in v.plan.impacts) ...[
      if (impact.moved > 0)
        SetupNote(
          text: l10n.schoolSetupImpactMoved(
            impact.moved,
            v.nameOf(impact.profileId),
          ),
          icon: Icons.swap_vert,
        ),
      if (impact.lost > 0)
        SetupNote(
          text: l10n.schoolSetupImpactLost(
            impact.lost,
            v.nameOf(impact.profileId),
          ),
          icon: Icons.warning_amber_outlined,
          error: true,
        ),
    ],
  ];
}
