import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/features/school/ui/school_setup_page.dart';
import 'package:wuselwall/features/school/ui/timetable_editor_page.dart';
import 'package:wuselwall/features/school/ui/timetable_import_page.dart';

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
    path: Routes.timetableImport,
    builder: (_, state) =>
        TimetableImportPage(args: state.extra as TimetableImportArgs?),
  ),
];
