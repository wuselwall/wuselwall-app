import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/features/school/application/timetable_setup_controller.dart';
import 'package:wuselwall/features/school/ui/school_setup_page.dart';
import 'package:wuselwall/features/school/ui/timetable_editor_page.dart';
import 'package:wuselwall/features/school/ui/timetable_setup_page.dart';

/// The pages of the Stundenplan (ADR-024): the router has them only while the module is
/// on.
final List<RouteBase> schoolRoutes = [
  materialRoute(
    path: Routes.schoolSetup,
    builder: (_, state) =>
        SchoolSetupPage(initialSchoolId: state.uri.queryParameters['school']),
  ),
  materialRoute(
    path: Routes.timetableEdit,
    builder: (_, state) =>
        TimetableEditorPage(args: state.extra as TimetableEditArgs?),
  ),
  materialRoute(
    path: Routes.timetableSetup,
    builder: (_, state) => TimetableSetupPage(
      args:
          state.extra as TimetableSetupArgs? ??
          TimetableSetupArgs(
            childId: state.uri.queryParameters['child'],
            schoolId: state.uri.queryParameters['school'],
          ),
    ),
  ),
];
