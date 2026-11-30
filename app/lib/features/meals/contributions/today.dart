import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/meals/ui/meals_today.dart';
import 'package:wuselwall/features/today/application/today_slots.dart';

/// What this module adds to the adult Today tab (ADR-024): today's warm meals in the
/// agenda, after the chores.
final List<Contribution<Object?>> mealsTodayContributions = [
  todayAgendaSlot.add(mealsTodayBlock, order: 20),
  todayRefreshSlot.add(refreshMealsToday),
];
