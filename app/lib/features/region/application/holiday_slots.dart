import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/modules/family_module.dart';

// The places where modules add to the family's holidays (ADR-024). The holidays are core
// (`features/region`): they are listed, entered, changed, removed and imported whatever is
// switched off. A holiday may belong to one school ([HolidayRecord.schoolId]); the schools
// come from the module that keeps them, and without it a holiday is the whole family's.

/// A school a holiday can belong to: its id, its name, and its region for the import.
typedef HolidaySchool = ({String id, String name, String? region});

/// The schools a holiday can be given to, read with the page's [WidgetRef]. None while no
/// module offers any: then a holiday is for the whole family, as the data allows.
const holidaySchoolsSlot =
    ModuleSlot<List<HolidaySchool> Function(WidgetRef ref)>('holidays.schools');

/// What else must be read again after the holidays changed on this device, at once
/// rather than when the server's notice arrives (the timetable's own copy of them).
const holidaysChangedSlot = ModuleSlot<void Function(WidgetRef ref)>(
  'holidays.changed',
);
