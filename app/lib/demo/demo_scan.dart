import 'dart:typed_data';

import 'package:image_picker/image_picker.dart' show ImageSource, XFile;
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/demo/demo_data.dart';
import 'package:wuselwall/demo/demo_english.dart';
import 'package:wuselwall/features/school/data/scan_repository.dart';
import 'package:wuselwall/features/school/domain/school_models.dart';
import 'package:wuselwall/features/school/domain/timetable_import.dart';
import 'package:wuselwall/features/school/ui/timetable_scan.dart';

/// The demo has no camera and no files: every way of picking gives one stand-in sheet,
/// and the "server" reads it as [demoKindergartenSheet]. So the guided timetable setup
/// (issue #388) can be shown with every step: named slots, a break, a sheet's "X", a
/// subject the family has and one it has not.
class DemoScanRepository implements ScanRepository {
  const DemoScanRepository();

  @override
  Future<Result<ScanResult>> scan({
    required Uint8List image,
    required String mime,
    List<String> languages = const [],
    List<String> subjects = const [],
    List<SubjectRecord> subjectList = const [],
  }) async =>
      Ok(ScanResult(import: demoKindergartenSheet(), placed: 21, unplaced: 0));
}

/// A picture "taken" in the demo.
Future<XFile?> demoPickImage(ImageSource _) async => XFile.fromData(
  Uint8List.fromList(const [0xFF, 0xD8, 0xFF]),
  name: 'stundenplan.jpg',
  mimeType: 'image/jpeg',
);

/// A file "picked" in the demo.
Future<PickedFile?> demoPickFile() async => PickedFile(
  bytes: Uint8List.fromList(const [0x25, 0x50, 0x44, 0x46]),
  name: 'stundenplan.pdf',
);

/// A kindergarten's week as a scan reads it: arrival and pick-up as named rows (marked
/// "X" on the days they apply), a snack break, two blocks of the morning marked "X"
/// (general teaching), music (which the family has) and crafts (which it has not).
TimetableImport demoKindergartenSheet() {
  final music = demoShort('Mu');
  final crafts = DemoData.tr4('Werken', 'Crafts', 'Bricolage', 'Manualidades');
  final arrival = DemoData.tr4('Ankunft', 'Arrival', 'Accueil', 'Llegada');
  final pickup = DemoData.tr4('Verabschiedung', 'Pick-up', 'Sortie', 'Salida');
  final snack = DemoData.tr4('Znüni', 'Snack', 'Goûter', 'Merienda');
  return parseTimetableImportJson({
    'format': timetableImportFormat,
    'school': DemoData.tr4(
      'Kindergarten Sonnenblume',
      'Sunflower Kindergarten',
      'Maternelle des Tournesols',
      'Escuela infantil Girasol',
    ),
    'class': 'KG',
    'periods': [
      {'index': 1, 'starts': '08:15', 'ends': '09:45'},
      {'index': 2, 'starts': '10:00', 'ends': '11:30'},
    ],
    'slots': [
      {'index': 15, 'label': arrival, 'starts': '07:45', 'ends': '08:15'},
      {
        'kind': 'break',
        'label': snack,
        'starts': '09:45',
        'ends': '10:00',
        'after': 1,
      },
      {
        'index': 14,
        'label': pickup,
        'starts': '11:30',
        'ends': '11:45',
        'after': 2,
      },
    ],
    'lessons': [
      for (var day = 1; day <= 5; day++) ...[
        {'day': day, 'period': 15, 'subject': 'X', 'title': arrival},
        {'day': day, 'period': 1, 'subject': 'X'},
        {
          'day': day,
          'period': 2,
          'subject': switch (day) {
            1 || 4 => music,
            2 || 5 => crafts,
            _ => 'X',
          },
        },
        // Wednesday ends with lunch, not with the pick-up row.
        if (day != 3)
          {'day': day, 'period': 14, 'subject': 'X', 'title': pickup},
      ],
    ],
  });
}
