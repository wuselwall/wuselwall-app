import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/rituals/ui/ritual_cards.dart';
import 'package:wuselwall/features/today/application/today_slots.dart';

/// What this module adds to the adult Today tab (ADR-024): the day's rituals (a
/// birthday, the weekly review, the table question, a countdown, a wish), after the
/// trip and before the agenda.
final List<Contribution<Object?>> ritualsTodayContributions = [
  todayCardSlot.add(const RitualCards(), order: 20),
];
