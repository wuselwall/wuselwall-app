import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/tasks/ui/approvals_card.dart';
import 'package:wuselwall/features/tasks/ui/tasks_today.dart';
import 'package:wuselwall/features/today/application/today_slots.dart';

/// What this module adds to the adult Today tab (ADR-024): what a guardian has to
/// decide, under the notices, and the acting profile's chores in the agenda, after the
/// appointments.
final List<Contribution<Object?>> tasksTodayContributions = [
  todayAlertSlot.add(const ApprovalsCard()),
  todayAgendaSlot.add(tasksTodayBlock, order: 10),
  todayRefreshSlot.add(refreshTasksToday),
];
