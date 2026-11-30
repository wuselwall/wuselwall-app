import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/region/application/holiday_slots.dart';
import 'package:wuselwall/features/school/application/school_providers.dart';

/// What this module adds to the family's holidays (ADR-024, `features/region`): its
/// schools, so a holiday can be given to one of them, and the timetable's copy of the
/// holidays, read again as soon as they change on this device.
final List<Contribution<Object?>> schoolHolidaysContributions = [
  holidaySchoolsSlot.add(
    (ref) => [
      for (final s in ref.watch(schoolDataProvider).value?.schools ?? const [])
        (id: s.id, name: s.name, region: s.regionCode),
    ],
  ),
  holidaysChangedSlot.add((ref) {
    ref
      ..invalidate(schoolDataProvider)
      ..invalidate(schoolWeekProvider);
  }),
];
