import 'package:flutter/material.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/calendar/ui/editor/event_draft.dart';
import 'package:wuselwall/features/calendar/ui/event_icon_picker.dart';

/// The event editor's part of a lighter day (specs/27): a picture, "Darauf freuen wir
/// uns", and whether it is one of the family's traditions, with its meal.
class EventRitualFields extends StatefulWidget {
  const EventRitualFields({
    required this.draft,
    required this.onChanged,
    this.iconProposed = false,
    this.onIconChosen,
    super.key,
  });

  final EventDraft draft;
  final VoidCallback onChanged;

  /// The draft's picture was proposed from the title (specs/29 feature 3): it is
  /// outlined, not filled, and a line says so until a picture is tapped.
  final bool iconProposed;

  /// A picture (or none) was tapped: the choice is the family's own from now on.
  final VoidCallback? onIconChosen;

  @override
  State<EventRitualFields> createState() => _EventRitualFieldsState();
}

class _EventRitualFieldsState extends State<EventRitualFields> {
  late final _meal = TextEditingController(text: widget.draft.traditionMeal);

  @override
  void dispose() {
    _meal.dispose();
    super.dispose();
  }

  void _change(void Function(EventDraft d) apply) {
    apply(widget.draft);
    widget.onChanged();
  }

  void _pick(String? key) {
    widget.onIconChosen?.call();
    _change((d) => d.iconKey = key);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final d = widget.draft;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Tokens.space2),
        Text(l10n.eventIconLabel, style: theme.textTheme.labelLarge),
        if (widget.iconProposed && d.iconKey != null)
          Text(
            l10n.iconProposedFromTitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        const SizedBox(height: Tokens.space2),
        EventIconRow(
          selected: d.iconKey,
          proposed: widget.iconProposed,
          onPicked: _pick,
        ),
        SwitchListTile(
          key: const ValueKey('event-countdown'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.eventCountdownTitle),
          subtitle: Text(l10n.eventCountdownHelp),
          value: d.countdown,
          onChanged: (v) => _change((d) => d.countdown = v),
        ),
        SwitchListTile(
          key: const ValueKey('event-tradition'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.eventTraditionTitle),
          subtitle: Text(l10n.eventTraditionHelp),
          value: d.tradition,
          onChanged: (v) => _change((d) => d.tradition = v),
        ),
        if (d.tradition) ...[
          TextField(
            key: const ValueKey('event-tradition-meal'),
            controller: _meal,
            maxLength: 120,
            decoration: InputDecoration(
              labelText: l10n.eventTraditionMeal,
              hintText: l10n.eventTraditionMealHint,
            ),
            onChanged: (v) => _change((d) => d.traditionMeal = v),
          ),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'lunch', label: Text(l10n.mealsSlotLunch)),
              ButtonSegment(value: 'dinner', label: Text(l10n.mealsSlotDinner)),
            ],
            selected: {d.traditionMealSlot == 'lunch' ? 'lunch' : 'dinner'},
            onSelectionChanged: (s) =>
                _change((d) => d.traditionMealSlot = s.first),
          ),
        ],
      ],
    );
  }
}
