import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/calendar/domain/event_templates.dart';
import 'package:wuselwall/features/calendar/domain/tradition_starters.dart';

/// What the editor receives. An existing appointment is opened with its [eventId] and
/// the occurrence it was tapped on (its title shows at once, and its original start
/// identifies the occurrence when only this one changes). A new event may name the
/// tapped [date]; without one it starts today. A tap on a free time of the grid names
/// its [startMinute] as well. A new tradition starts from its
/// [tradition] template (Kalender → *Neue Tradition*), a new event from the [template]
/// chosen on the new-event page (specs/28). Null: a new event starting today.
class EventEditArgs {
  const EventEditArgs({
    this.eventId,
    this.occurrence,
    this.date,
    this.startMinute,
    this.allDay = false,
    this.tradition,
    this.template,
  });

  final String? eventId;
  final Occurrence? occurrence;

  /// The local day a new event starts on.
  final DateTime? date;

  /// The time of day a new event starts at, in minutes from midnight: the free time
  /// tapped in the grid. Null: the next full hour, or the template's own time.
  final int? startMinute;

  /// Start in the editor with a one-day all-day appointment.
  final bool allDay;

  /// A new tradition's starting point; null for anything else.
  final TraditionTemplate? tradition;

  /// A new event's starting point; null for an empty editor.
  final EventTemplate? template;
}
