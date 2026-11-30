import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/calendar/application/calendar_slots.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/calendar/domain/event_templates.dart';
import 'package:wuselwall/features/school/ui/pack_item_sheet.dart';

/// What this module adds to the `calendar` shell's slots (ADR-024): the school section of
/// *Neuer Termin* (specs/28 "School"), for a family with a child: a thing to bring, then
/// the six school templates.
final List<Contribution<Object?>> schoolCalendarContributions = [
  newEventSectionSlot.add(
    NewEventSection(
      title: (l10n) => l10n.eventTemplatesSchool,
      shown: (place) => place.members.any((m) => m.isChild),
      tiles: [
        // Not an event: a thing a child brings on a day, which joins that day's packing
        // list (specs/15 "One-off things to bring").
        NewEventTile(
          key: const ValueKey('event-template-pack-item'),
          title: (l10n) => l10n.packItemTile,
          line: (l10n) => l10n.packItemTileHelp,
          icon: Icons.backpack_outlined,
          offered: _canNote,
          onTap: _packItem,
        ),
      ],
      starters: EventStarter.schoolOnes,
    ),
  ),
];

// A typed function, not a closure: a closure that reads a provider here would make the
// list of modules infer its own type through itself.
bool _canNote(WidgetRef ref) => ref.watch(canNotePackItemProvider);

/// Notes a thing to bring, for the day in view when it is ahead, else for tomorrow;
/// when one was noted, *Neuer Termin* closes as well.
Future<bool> _packItem(BuildContext context, NewEventPlace place) {
  final today = dateOnly(place.now);
  final inView = place.date == null ? null : dateOnly(place.date!);
  return showPackItemSheet(
    context,
    date: inView != null && inView.isAfter(today) ? inView : null,
  );
}
