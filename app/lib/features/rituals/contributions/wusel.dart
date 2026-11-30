import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/rituals/application/ritual_providers.dart';
import 'package:wuselwall/features/rituals/application/today_tradition_provider.dart';
import 'package:wuselwall/features/rituals/domain/countdown.dart';
import 'package:wuselwall/features/wusel/application/wusel_slots.dart';

/// What this module adds to the `wusel` shell's slots (ADR-024): today's tradition for
/// the wall Wusel's morning line, and the countdown at "Morgen!" or "Heute!" he waves
/// for (specs/27 "Familientraditionen", "Vorfreude").
final List<Contribution<Object?>> ritualsWuselContributions = [
  wallWuselOccasionSlot.add((ref) => ref.watch(todayTraditionProvider)),
  wallWuselWaveSlot.add((ref) {
    final soon = waveFor(
      ref.watch(countdownsProvider),
      ref.watch(ritualTodayProvider),
    );
    return soon == null ? null : (soon.kind, soon.date, soon.title);
  }),
];
