import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/board/application/board_slots.dart';
import 'package:wuselwall/features/school/ui/child_week_detail.dart';

/// What the Stundenplan adds to the wall (ADR-024, specs/15): a child's name opens
/// their week's timetable with the things to bring. The school spans in the children's
/// rows come with the week board's own answer, which is empty while the module is off.
final List<Contribution<Object?>> schoolBoardContributions = [
  boardChildWeekSlot.add(openChildWeek),
];
