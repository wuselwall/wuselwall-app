import 'package:flutter/material.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/calendar/ui/editor/event_draft.dart';

/// The event editor's part of the rituals (specs/27): "Darauf freuen wir uns", and
/// whether it is one of the family's traditions, with its meal. (The picture above it is
/// the calendar's.)
class EventRitualFields extends StatefulWidget {
  const EventRitualFields({
    required this.draft,
    required this.onChanged,
    super.key,
  });

  final EventDraft draft;
  final VoidCallback onChanged;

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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final d = widget.draft;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
