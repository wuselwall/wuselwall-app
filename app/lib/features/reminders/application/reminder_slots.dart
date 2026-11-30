import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/reminders/domain/reminder_plan.dart';
import 'package:wuselwall/features/settings/domain/household_setting.dart';
import 'package:wuselwall/l10n/generated/app_localizations.dart';

// The places where modules add to the phone's reminders (ADR-024, Q47). The plan reads
// them with `ref.slot(...)` and names no module. A module that is off plans nothing, and
// the next plan replaces every scheduled notification, so what it planned before is gone.

/// What a module's planner is asked: for whom and when, in which words, with the
/// household's settings as the plan read them.
class ReminderRequest {
  const ReminderRequest({
    required this.householdId,
    required this.actor,
    required this.now,
    required this.l10n,
    required this.settings,
    required this.morning,
  });

  final String householdId;

  /// The person acting on this phone: the plan is theirs.
  final String actor;
  final DateTime now;
  final AppLocalizations l10n;

  /// Every setting entry; a member setting is looked up with `profileId: actor`.
  final List<SettingEntry> settings;

  /// Whether the person has the morning summary on (`notify.morning_summary`).
  final bool morning;

  /// Today's local date.
  DateTime get today => DateTime(now.year, now.month, now.day);
}

/// Adds to each morning summary: a module's count of the day and what waits.
typedef MorningPlanner = Future<MorningAddition> Function(
  Ref ref,
  ReminderRequest request,
);

/// A module's own reminders for the next [planDays].
typedef ReminderPlanner = Future<List<Reminder>> Function(
  Ref ref,
  ReminderRequest request,
);

/// What the modules add to the morning summary (the chores of the day, the approvals).
const reminderMorningSlot = ModuleSlot<MorningPlanner>('reminders.morning');

/// The modules' own reminders (the evening packing reminder).
const reminderPlannerSlot = ModuleSlot<ReminderPlanner>('reminders.planner');
