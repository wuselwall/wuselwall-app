import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/calendar/domain/event_templates.dart';
import 'package:wuselwall/features/calendar/ui/editor/event_draft.dart';

// The places where modules add to the calendar (ADR-024): its buttons, the tap on an
// appointment, the event editor, *Neuer Termin* and the page that takes a calendar file.
// The calendar reads them with `ref.slot(...)` and names no module; a module that is off
// adds nothing.

/// A small button that floats above the calendar's own ones (the way to the trips). Only
/// on an adult's calendar wider than a phone: a phone and a child's calendar keep the one
/// button "Neuer Termin".
class CalendarFabAction {
  const CalendarFabAction({
    required this.id,
    required this.icon,
    required this.tooltip,
    required this.offered,
    required this.onPressed,
  });

  /// Names its key (`calendar-<id>`) and its hero tag.
  final String id;
  final IconData icon;
  final String Function(AppLocalizations l10n) tooltip;

  /// Whether it floats now, watched while the calendar builds.
  final bool Function(WidgetRef ref) offered;
  final void Function(BuildContext context) onPressed;
}

/// The small floating buttons above "Neuer Termin", top first (the trips, a new
/// tradition).
const calendarFabSlot = ModuleSlot<CalendarFabAction>('calendar.fab');

/// Opens an appointment of the grid somewhere else than in the editor (a trip's entry
/// opens its trip). Answers true when it did; the first one that does wins, and without
/// one the editor opens.
typedef CalendarOccurrenceOpener = bool Function(
  BuildContext context,
  Occurrence occurrence,
);

const calendarOccurrenceOpenSlot = ModuleSlot<CalendarOccurrenceOpener>(
  'calendar.occurrence_open',
);

/// What the editor hands a module's fields: the form's draft, which is saved through the
/// calendar's own repository, and the call that redraws the form after a change.
typedef EventEditorFields = ({EventDraft draft, VoidCallback onChanged});

/// Fields of the event editor after the repeat and the picture, before "Speichern"
/// (whether it counts down, whether it is a tradition). A module shows nothing for a draft
/// it has nothing to say about (a zero-size widget).
const eventEditorFieldsSlot = ModuleSlot<Widget Function(EventEditorFields)>(
  'calendar.editor_fields',
);

/// Under the note that an appointment belongs elsewhere and is changed there (a trip's
/// entry): the way there. Nothing for an event the module does not own (a zero-size
/// widget).
const eventOwnerActionSlot = ModuleSlot<Widget Function(CalendarEvent event)>(
  'calendar.owner_action',
);

/// Where *Neuer Termin* was opened: the day in view when there is one, the clock, and
/// the family's active members.
typedef NewEventPlace = ({
  DateTime? date,
  DateTime now,
  List<({String id, bool isChild})> members,
});

/// A tile of *Neuer Termin* that is not a template: it starts something of its own.
class NewEventTile {
  const NewEventTile({
    required this.key,
    required this.title,
    required this.line,
    required this.icon,
    required this.offered,
    required this.onTap,
    this.after,
    this.lead = false,
  });

  final Key key;
  final String Function(AppLocalizations l10n) title;
  final String Function(AppLocalizations l10n) line;
  final IconData icon;

  /// Whether it shows now, watched while the page builds.
  final bool Function(WidgetRef ref) offered;

  /// In [newEventTileSlot]: placed right after this built-in tile, wherever the family's
  /// habits put it; null places it at the end of the built-in tiles.
  final EventStarter? after;

  /// In [newEventTileSlot]: placed before the built-in starters, after *Ohne Vorlage* and
  /// the file tile (a new family tradition); [after] is then ignored.
  final bool lead;

  /// What a tap does. True closes *Neuer Termin* as well.
  final Future<bool> Function(BuildContext context, NewEventPlace place) onTap;
}

/// Tiles among the built-in ones of *Neuer Termin* (a new family tradition before them,
/// planning a whole trip beside the holiday tile).
const newEventTileSlot = ModuleSlot<NewEventTile>('calendar.new_event_tile');

/// A section of *Neuer Termin* under the built-in tiles: its own [tiles] first, then the
/// built-in [starters] it gathers, in the family's habits' order.
class NewEventSection {
  const NewEventSection({
    required this.title,
    required this.shown,
    this.tiles = const [],
    this.starters = const [],
  });

  final String Function(AppLocalizations l10n) title;

  /// Whether this family has any use for it.
  final bool Function(NewEventPlace place) shown;
  final List<NewEventTile> tiles;
  final List<EventStarter> starters;
}

/// The sections under the built-in tiles (the school's).
const newEventSectionSlot = ModuleSlot<NewEventSection>(
  'calendar.new_event_section',
);

/// Somewhere else a calendar file can go than into the calendar (into a trip).
class EventFileDestination {
  const EventFileDestination({
    required this.offered,
    required this.button,
    this.takesSeveral,
  });

  /// Whether it is offered now, watched while the page builds.
  final bool Function(WidgetRef ref) offered;

  /// The note for a file with several events, which the calendar refuses but this
  /// destination takes; null when it takes none.
  final String Function(AppLocalizations l10n)? takesSeveral;

  /// Its button for [bytes]: [filled] when it is the page's one action.
  final Widget Function(Uint8List bytes, {required bool filled}) button;
}

/// The other destinations of "Termin übernehmen", under its own button.
const eventFileDestinationSlot = ModuleSlot<EventFileDestination>(
  'calendar.file_destination',
);

/// What the enabled modules put into [slot], read once from [context] (for a tap).
List<T> readSlot<T>(BuildContext context, ModuleSlot<T> slot) =>
    ProviderScope.containerOf(
      context,
      listen: false,
    ).read(slotProvider(slot)).cast<T>();
