import 'package:flutter/foundation.dart';

/// A new tradition as the editor opens it: weekly on [start]'s weekday, the whole
/// family, always on the wall. [title] empty for the family's own. The calendar's (core):
/// the editor opens it; where it comes from (the starters of *Neue Tradition*) is the
/// rituals'.
@immutable
class TraditionTemplate {
  const TraditionTemplate({
    required this.title,
    required this.start,
    required this.end,
    this.allDay = false,
    this.iconKey,
    this.meal = '',
    this.mealSlot = 'dinner',
  });

  /// The family's own tradition: no name or picture yet, an hour from [start].
  factory TraditionTemplate.own(DateTime start) => TraditionTemplate(
    title: '',
    start: start,
    end: start.add(const Duration(hours: 1)),
  );

  final String title;

  /// Timed: the instants; all-day: the dates (inclusive).
  final DateTime start;
  final DateTime end;
  final bool allDay;
  final String? iconKey;

  /// The meal in a few words; empty for none.
  final String meal;
  final String mealSlot;
}
