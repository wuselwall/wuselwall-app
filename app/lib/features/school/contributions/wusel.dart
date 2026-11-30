import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/school/application/school_providers.dart';
import 'package:wuselwall/features/school/domain/school_models.dart';
import 'package:wuselwall/features/wusel/application/wusel_slots.dart';

/// What this module adds to the `wusel` shell's slots (ADR-024): the holidays for the
/// sky's Ferien ribbon. Holidays are core data (regions), but today they reach the app
/// only through the timetable's read; once a core holidays provider exists, the sky
/// reads that instead and this goes.
final List<Contribution<Object?>> schoolWuselContributions = [
  skyHolidaysSlot.add(
    (ref) => [
      for (final h
          in ref.watch(schoolDataProvider).value?.holidays ??
              const <HolidayRecord>[])
        (startsOn: h.startsOn, endsOn: h.endsOn, kind: h.kind),
    ],
  ),
];
