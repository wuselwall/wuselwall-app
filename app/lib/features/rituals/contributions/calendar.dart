import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/core/time/clock.dart';
import 'package:wuselwall/features/calendar/application/calendar_providers.dart';
import 'package:wuselwall/features/calendar/application/calendar_slots.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/rituals/ui/event_ritual_fields.dart';
import 'package:wuselwall/features/rituals/ui/new_tradition_sheet.dart';
import 'package:wuselwall/features/wusel/application/wusel_settings.dart';

/// What this module adds to the `calendar` shell's slots (ADR-024, specs/27): a new family
/// tradition, as a small button above "Neuer Termin" and as the first tile of *Neuer
/// Termin*, and in the event editor whether the appointment counts down and whether it
/// is a tradition.
final List<Contribution<Object?>> ritualsCalendarContributions = [
  // Under the trips' button, right above "Neuer Termin".
  calendarFabSlot.add(
    CalendarFabAction(
      id: 'new-tradition',
      icon: Icons.celebration_outlined,
      tooltip: (l10n) => l10n.calendarNewTradition,
      offered: _offered,
      onPressed: _openFromCalendar,
    ),
    order: 10,
  ),
  newEventTileSlot.add(
    NewEventTile(
      key: const ValueKey('event-template-tradition'),
      title: (l10n) => l10n.calendarNewTradition,
      // One example: a second one no longer fits a phone's tile.
      line: (l10n) => '${l10n.traditionStarterGameNight}, …',
      icon: Icons.celebration_outlined,
      lead: true,
      offered: _offered,
      onTap: _openFromNewEvent,
    ),
  ),
  eventEditorFieldsSlot.add((fields) => _RitualFields(fields: fields)),
];

// Typed functions, not closures: a closure that reads a provider here would make the
// list of modules infer its own type through itself.

/// Traditions need a server that keeps them (a lighter day, ADR-020).
bool _offered(WidgetRef ref) => ref.watch(lighterDaySupportedProvider);

/// From the calendar's button: from the day in view, not always today.
void _openFromCalendar(BuildContext context) {
  final container = ProviderScope.containerOf(context, listen: false);
  final now = container.read(nowProvider);
  unawaited(
    openNewTradition(
      context,
      inView: container.read(calendarViewProvider).newEventDay(now),
      now: now,
    ),
  );
}

/// From *Neuer Termin*: the day it was opened for. The page stays open underneath.
Future<bool> _openFromNewEvent(
  BuildContext context,
  NewEventPlace place,
) async {
  unawaited(
    openNewTradition(
      context,
      inView: dateOnly(place.date ?? place.now),
      now: place.now,
    ),
  );
  return false;
}

/// The fields for an appointment, not a presence entry, on a server that keeps them.
class _RitualFields extends ConsumerWidget {
  const _RitualFields({required this.fields});

  final EventEditorFields fields;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (fields.draft.kind == EventKind.presence ||
        !ref.watch(lighterDaySupportedProvider)) {
      return const SizedBox.shrink();
    }
    return EventRitualFields(draft: fields.draft, onChanged: fields.onChanged);
  }
}
