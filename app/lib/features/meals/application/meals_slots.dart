import 'package:flutter/widgets.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/meals/domain/meal_models.dart';

// The places where other modules add to the meal plan (ADR-024). The meal plan reads them
// with `ref.slot(...)` and names no module; a module that is off adds nothing.

/// One day of the plan as the week shows it: the day, the Monday of its week, the entries
/// planned on it, and which of its slots are warm meals (`meals.warm_meal.*`).
typedef MealsPlanDay = ({
  DateTime date,
  DateTime weekStart,
  List<MealEntry> entries,
  List<PlanSlot> warm,
});

/// What a module shows above the week, given its Monday: the children's wishes waiting
/// for a day.
const mealsWeekHeaderSlot = ModuleSlot<Widget Function(DateTime weekStart)>(
  'meals.week_header',
);

/// What a module shows at the end of a day, under its meals: a tradition's meal to plan
/// with one tap. Nothing for a day it has nothing for (a zero-size widget).
const mealsDaySlot = ModuleSlot<Widget Function(MealsPlanDay day)>('meals.day');

/// What a module shows on a planned meal, between its slot and its title: whose wish it
/// was. Nothing for a meal it has nothing to say about (a zero-size widget).
const mealsEntryMarkSlot = ModuleSlot<Widget Function(MealEntry entry)>(
  'meals.entry_mark',
);
