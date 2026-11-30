import 'package:wuselwall/features/board/domain/week_board.dart' show parseDate;
import 'package:wuselwall/features/calendar/domain/calendar_models.dart'
    show isoDate;

/// One holiday of the family (`api.school_holidays`): a public holiday or school holidays
/// (Ferien), for the whole household ([schoolId] null) or for one school. Regions and
/// holidays are core (ADR-024): the calendar's month view reads them whatever modules are
/// on; the Stundenplan edits a school's own.
class HolidayRecord {
  const HolidayRecord({
    required this.id,
    required this.name,
    required this.startsOn,
    required this.endsOn,
    this.schoolId,
    this.kind = 'holiday',
    this.source = 'manual',
  });

  factory HolidayRecord.fromJson(Map<String, dynamic> json) => HolidayRecord(
    id: json['id'] as String,
    schoolId: json['school_id'] as String?,
    name: json['name'] as String,
    startsOn: parseDate(json['starts_on'] as String),
    endsOn: parseDate(json['ends_on'] as String),
    kind: json['kind'] as String? ?? 'holiday',
    source: json['source'] as String? ?? 'manual',
  );

  final String id;
  final String? schoolId;
  final String name;
  final DateTime startsOn;

  /// Inclusive.
  final DateTime endsOn;
  final String kind;

  /// 'manual', or 'imported' for a row taken from the region's holiday feed.
  final String source;

  bool get isImported => source == 'imported';

  bool overlaps(DateTime from, DateTime to) =>
      !endsOn.isBefore(from) && !startsOn.isAfter(to);

  Map<String, dynamic> toJson({String? id}) => {
    'id': ?id,
    'school_id': schoolId,
    'name': name,
    'starts_on': isoDate(startsOn),
    'ends_on': isoDate(endsOn),
    'kind': kind,
    // An imported holiday stays imported when the family changes its dates.
    'source': source,
  };
}
