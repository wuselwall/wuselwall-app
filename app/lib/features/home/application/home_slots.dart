import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/calendar/ui/calendar_section.dart';
import 'package:wuselwall/features/home/application/home_section.dart';
import 'package:wuselwall/features/home/application/home_tab.dart';
import 'package:wuselwall/features/today/ui/today_section.dart';

/// A module's destination of the adult home: which tab it fills, and with what.
typedef HomeTabSection = ({HomeTab tab, HomeSection section});

/// The adult home's destinations that modules add (ADR-024). Today and the calendar are
/// core and always there.
const homeSectionSlot = ModuleSlot<HomeTabSection>('home.section');

/// Each destination's section: the core ones and those of the modules that are on. A tab
/// without a section is not offered ([homeTabsProvider]).
final homeSectionsProvider = Provider<Map<HomeTab, HomeSection>>((ref) {
  return {
    HomeTab.today: todaySection,
    HomeTab.calendar: calendarSection,
    for (final entry in ref.slot(homeSectionSlot)) entry.tab: entry.section,
  };
});
