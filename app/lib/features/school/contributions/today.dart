import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/today/application/today_slots.dart';
import 'package:wuselwall/features/today/domain/getting_started.dart';

/// What this module adds to the adult Today tab (ADR-024): where the getting-started
/// card's Stundenplan step leads, the school's setup page.
final List<Contribution<Object?>> schoolTodayContributions = [
  todayStartStepSlot.add((item: StartItem.school, route: Routes.schoolSetup)),
];
