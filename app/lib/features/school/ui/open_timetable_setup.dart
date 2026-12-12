import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/features/identity/ui/guardian_gate.dart';
import 'package:wuselwall/features/school/application/timetable_setup_controller.dart';
import 'package:wuselwall/features/school/domain/timetable_import.dart';

/// Opens the guided timetable setup (issue #388) after the guardian check, with [childId]
/// and [schoolId] preselected and an [import] already read (a scan, a pasted text).
/// [checked]: the caller has just asked for the guardian.
Future<void> openTimetableSetup(
  BuildContext context,
  WidgetRef ref, {
  String? childId,
  String? schoolId,
  TimetableImport? import,
  int unplaced = 0,
  bool checked = false,
}) async {
  if (!checked && (!await ensureGuardian(context, ref) || !context.mounted)) {
    return;
  }
  await context.push<void>(
    Routes.timetableSetup,
    extra: TimetableSetupArgs(
      childId: childId,
      schoolId: schoolId,
      import: import,
      unplaced: unplaced,
    ),
  );
}
