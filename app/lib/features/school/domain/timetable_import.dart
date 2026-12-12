import 'dart:convert';

import 'package:flutter/material.dart' show TimeOfDay;
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/school/domain/school_models.dart';
import 'package:wuselwall/features/school/domain/slots.dart';

/// The timetable import payload (specs/24 "The payload"): what a parent pastes after an
/// assistant read the school's sheet, what an assistant proposes over MCP, and what a
/// scan will produce. Names, never ids: subjects by their short name or name, days by
/// number or name in any of the app's languages, lessons by period or by clock time.
///
/// Parsing is tolerant about the wrapping (a code fence, prose around the JSON) and
/// strict about the shape. Resolution against the household's subjects and bell times is
/// a separate step ([resolveImport]), so the preview can show what will be created.
const timetableImportFormat = 'wuselwall-timetable/1';

/// The upper bounds, shared with the server's shape check (`app.proposal_check`).
const importMaxLessons = 200;
const importMaxCare = 10;
const importMaxPeriods = 15;

/// One lesson as the payload names it. Either [period] or both times are set.
class ImportLesson {
  const ImportLesson({
    required this.weekday,
    required this.subject,
    this.period,
    this.starts,
    this.ends,
    this.subjectName,
    this.teacher,
    this.room,
    this.parity = 'all',
    this.like,
    this.title,
  });

  /// ISO weekday, 1 = Monday.
  final int weekday;
  final int? period;
  final TimeOfDay? starts;
  final TimeOfDay? ends;

  /// The short name on the sheet ("Ma"), or a full name when that is all there is.
  final String subject;

  /// The long name, when the payload gives both ("Mathematik").
  final String? subjectName;
  final String? teacher;
  final String? room;

  /// 'all', 'a' or 'b'.
  final String parity;

  /// The household's subject this word may be, by the scan's reading ("HSU" is
  /// Sachunterricht): the preview offers it instead of a new subject.
  final String? like;

  /// The label of the named row the cell stands in ("Ankunft"), sent when the cell holds
  /// only a mark: the row applies that day, and the mark is no subject.
  final String? title;

  /// A cell that only says "this named slot applies today".
  bool get isSlotMark => title != null && isGenericSubjectMark(subject);
}

/// A care row (Hort, an AG): a name, times and weekdays.
class ImportCare {
  const ImportCare({
    required this.title,
    required this.days,
    required this.starts,
    required this.ends,
  });

  final String title;
  final Set<int> days;
  final TimeOfDay starts;
  final TimeOfDay ends;
}

/// A bell time the sheet shows: the lesson's index and its clock times.
class ImportPeriod {
  const ImportPeriod({
    required this.index,
    required this.starts,
    required this.ends,
  });

  final int index;
  final TimeOfDay starts;
  final TimeOfDay ends;
}

/// A row of the sheet that is no lesson (the payload's `slots`, in reading order): a
/// named row ("Ankunft") or a break ("Znüni"). Times only where the sheet prints them.
class ImportSlot {
  const ImportSlot({
    required this.label,
    this.index,
    this.isBreak = false,
    this.starts,
    this.ends,
    this.after,
  });

  /// At most 40 characters.
  final String label;

  /// A named row's index (15, 14, …): the `period` of the lessons in that row. Null on a
  /// break, whose cells are never lessons.
  final int? index;
  final bool isBreak;
  final TimeOfDay? starts;
  final TimeOfDay? ends;

  /// The index of the lesson or named row directly above; null for the first row.
  final int? after;

  bool get isNamed => !isBreak;
}

/// The parsed payload.
class TimetableImport {
  const TimetableImport({
    required this.lessons,
    this.member,
    this.school,
    this.classLabel,
    this.weekCycle,
    this.periods = const [],
    this.slots = const [],
    this.care = const [],
  });

  final String? member;
  final String? school;
  final String? classLabel;

  /// 'weekly', 'ab' or null (unknown: 'ab' when any lesson names a parity).
  final String? weekCycle;
  final List<ImportPeriod> periods;

  /// The sheet's named rows and breaks; empty from a source that does not tell them.
  final List<ImportSlot> slots;
  final List<ImportLesson> lessons;
  final List<ImportCare> care;

  bool get usesParity => lessons.any((l) => l.parity != 'all');

  /// The cycle to use: the payload's, else A/B when a lesson names a week.
  String get effectiveCycle => weekCycle ?? (usesParity ? 'ab' : 'weekly');

  /// The payload as the server stores it (a proposal) and as the app sends it on.
  Map<String, dynamic> toJson() => {
    'format': timetableImportFormat,
    'member': ?member,
    'school': ?school,
    'class': ?classLabel,
    'week_cycle': ?weekCycle,
    if (periods.isNotEmpty)
      'periods': [
        for (final p in periods)
          {'index': p.index, 'starts': _hm(p.starts), 'ends': _hm(p.ends)},
      ],
    if (slots.isNotEmpty)
      'slots': [
        for (final s in slots)
          {
            'index': ?s.index,
            if (s.isBreak) 'kind': 'break',
            'label': s.label,
            'starts': ?_hmOrNull(s.starts),
            'ends': ?_hmOrNull(s.ends),
            'after': ?s.after,
          },
      ],
    'lessons': [
      for (final l in lessons)
        {
          'day': l.weekday,
          'period': ?l.period,
          'starts': ?_hmOrNull(l.starts),
          'ends': ?_hmOrNull(l.ends),
          'subject': l.subject,
          'name': ?l.subjectName,
          'title': ?l.title,
          'like': ?l.like,
          'teacher': ?l.teacher,
          'room': ?l.room,
          if (l.parity != 'all') 'week': l.parity,
        },
    ],
    if (care.isNotEmpty)
      'care': [
        for (final c in care)
          {
            'title': c.title,
            'days': c.days.toList()..sort(),
            'starts': _hm(c.starts),
            'ends': _hm(c.ends),
          },
      ],
  };
}

/// Why a text could not be read as a payload. Each maps to one sentence in the app.
enum ImportError {
  /// No JSON object in the text.
  notJson,

  /// A JSON object, but not this format (no lessons, no grid).
  noLessons,

  /// More lessons, care rows or periods than the limits allow.
  tooMany,

  /// A lesson without a day, a period or times, or a subject.
  badLesson,

  /// A day that is no weekday number or name.
  badDay,

  /// A time that is not HH:MM.
  badTime,
}

class ImportParseException implements Exception {
  const ImportParseException(this.error, [this.detail]);

  final ImportError error;

  /// The offending value, for the message.
  final String? detail;

  @override
  String toString() => 'ImportParseException($error, $detail)';
}

/// Reads [text] as a payload. Throws [ImportParseException].
TimetableImport parseTimetableImport(String text) =>
    parseTimetableImportJson(_extractObject(text));

/// Reads an already decoded payload (a stored proposal). Throws [ImportParseException].
TimetableImport parseTimetableImportJson(Map<String, dynamic> json) {
  final cycle = _str(json['week_cycle'], 12)?.toLowerCase();
  final lessons = <ImportLesson>[];
  final rawLessons = json['lessons'];
  if (rawLessons is List) {
    for (final item in rawLessons) {
      if (item is! Map) throw const ImportParseException(ImportError.badLesson);
      final lesson = _lesson(item.cast<String, dynamic>());
      if (lesson != null) lessons.add(lesson);
    }
  }
  final grid = json['grid'];
  if (grid is Map) {
    for (final entry in grid.entries) {
      final weekday = parseWeekday(entry.key.toString());
      if (weekday == null) {
        throw ImportParseException(ImportError.badDay, entry.key.toString());
      }
      final cells = entry.value;
      if (cells is! List) {
        throw const ImportParseException(ImportError.badLesson);
      }
      for (var i = 0; i < cells.length; i++) {
        final cell = cells[i];
        if (cell == null) continue;
        if (cell is String) {
          final subject = cell.trim();
          if (subject.isEmpty || subject == '-' || subject == '—') continue;
          lessons.add(
            ImportLesson(
              weekday: weekday,
              period: i + 1,
              subject: _clip(subject, 60),
            ),
          );
        } else if (cell is Map) {
          final lesson = _lesson({
            ...cell.cast<String, dynamic>(),
            'day': weekday,
            'period': cell['period'] ?? i + 1,
          });
          if (lesson != null) lessons.add(lesson);
        } else {
          throw const ImportParseException(ImportError.badLesson);
        }
      }
    }
  }
  if (rawLessons is! List && grid is! Map) {
    throw const ImportParseException(ImportError.noLessons);
  }
  if (lessons.isEmpty) throw const ImportParseException(ImportError.noLessons);
  if (lessons.length > importMaxLessons) {
    throw const ImportParseException(ImportError.tooMany);
  }

  final periods = <ImportPeriod>[];
  final rawPeriods = json['periods'];
  if (rawPeriods is List) {
    if (rawPeriods.length > importMaxPeriods) {
      throw const ImportParseException(ImportError.tooMany);
    }
    for (final item in rawPeriods) {
      if (item is! Map) throw const ImportParseException(ImportError.badLesson);
      final index = _periodIndex(item['index']);
      final starts = parseClock(item['starts']?.toString() ?? '');
      final ends = parseClock(item['ends']?.toString() ?? '');
      if (index == null || starts == null || ends == null) {
        throw ImportParseException(
          ImportError.badTime,
          '${item['starts']}–${item['ends']}',
        );
      }
      if (minutesOf(ends) <= minutesOf(starts)) {
        throw ImportParseException(
          ImportError.badTime,
          '${item['starts']}–${item['ends']}',
        );
      }
      periods.add(ImportPeriod(index: index, starts: starts, ends: ends));
    }
  }

  // The named rows and breaks. Tolerant: a row without a label is skipped, a time the
  // sheet does not print (or that cannot be read) is simply absent.
  final slots = <ImportSlot>[];
  final rawSlots = json['slots'];
  if (rawSlots is List) {
    if (rawSlots.length > importMaxPeriods) {
      throw const ImportParseException(ImportError.tooMany);
    }
    for (final item in rawSlots) {
      if (item is! Map) continue;
      final label = _str(item['label'], 40);
      if (label == null) continue;
      final isBreak = _str(item['kind'], 12)?.toLowerCase() == 'break';
      final starts = parseClock(item['starts']?.toString() ?? '');
      var ends = parseClock(item['ends']?.toString() ?? '');
      if (starts == null ||
          (ends != null && minutesOf(ends) <= minutesOf(starts))) {
        ends = null;
      }
      slots.add(
        ImportSlot(
          label: label,
          index: isBreak ? null : _periodIndex(item['index']),
          isBreak: isBreak,
          starts: starts,
          ends: ends,
          after: _periodIndex(item['after']),
        ),
      );
    }
  }

  final care = <ImportCare>[];
  final rawCare = json['care'];
  if (rawCare is List) {
    if (rawCare.length > importMaxCare) {
      throw const ImportParseException(ImportError.tooMany);
    }
    for (final item in rawCare) {
      if (item is! Map) throw const ImportParseException(ImportError.badLesson);
      final title = _str(item['title'], 60);
      final starts = parseClock(item['starts']?.toString() ?? '');
      final ends = parseClock(item['ends']?.toString() ?? '');
      if (title == null) {
        throw const ImportParseException(ImportError.badLesson);
      }
      if (starts == null ||
          ends == null ||
          minutesOf(ends) <= minutesOf(starts)) {
        throw ImportParseException(
          ImportError.badTime,
          '${item['starts']}–${item['ends']}',
        );
      }
      final days = <int>{};
      final rawDays = item['days'];
      if (rawDays is List) {
        for (final d in rawDays) {
          final weekday = parseWeekday(d.toString());
          if (weekday == null) {
            throw ImportParseException(ImportError.badDay, d.toString());
          }
          days.add(weekday);
        }
      }
      if (days.isEmpty) continue;
      care.add(
        ImportCare(title: title, days: days, starts: starts, ends: ends),
      );
    }
  }

  return TimetableImport(
    member: _str(json['member'], 60),
    school: _str(json['school'], 120),
    classLabel: _str(json['class'], 20),
    weekCycle: cycle == 'ab' || cycle == 'weekly' ? cycle : null,
    periods: periods,
    slots: slots,
    lessons: lessons,
    care: care,
  );
}

/// The first JSON object in [text]: the whole text, or the part between the first `{`
/// and the last `}` when the assistant wrapped it in a code fence or a sentence.
Map<String, dynamic> _extractObject(String text) {
  final trimmed = text.trim();
  Object? decoded;
  try {
    decoded = jsonDecode(trimmed);
  } on FormatException {
    final start = trimmed.indexOf('{');
    final end = trimmed.lastIndexOf('}');
    if (start < 0 || end <= start) {
      throw const ImportParseException(ImportError.notJson);
    }
    try {
      decoded = jsonDecode(trimmed.substring(start, end + 1));
    } on FormatException {
      throw const ImportParseException(ImportError.notJson);
    }
  }
  if (decoded is! Map) throw const ImportParseException(ImportError.notJson);
  return decoded.cast<String, dynamic>();
}

ImportLesson? _lesson(Map<String, dynamic> item) {
  final subject = _str(item['subject'], 60) ?? _str(item['title'], 60);
  if (subject == null) {
    // An empty cell in a list is skipped, not an error: "Fr, 6. Stunde: —".
    if (item['subject'] == null || item['subject'].toString().trim().isEmpty) {
      return null;
    }
    throw const ImportParseException(ImportError.badLesson);
  }
  if (subject == '-' || subject == '—') return null;
  final rawDay = item['day'] ?? item['weekday'];
  if (rawDay == null) throw const ImportParseException(ImportError.badLesson);
  final weekday = parseWeekday(rawDay.toString());
  if (weekday == null) {
    throw ImportParseException(ImportError.badDay, rawDay.toString());
  }
  final period = _periodIndex(item['period']);
  TimeOfDay? starts;
  TimeOfDay? ends;
  if (item['starts'] != null || item['ends'] != null) {
    starts = parseClock(item['starts']?.toString() ?? '');
    ends = parseClock(item['ends']?.toString() ?? '');
    if (starts == null ||
        (ends != null && minutesOf(ends) <= minutesOf(starts))) {
      throw ImportParseException(
        ImportError.badTime,
        '${item['starts']}–${item['ends']}',
      );
    }
  }
  if (period == null && starts == null) {
    throw const ImportParseException(ImportError.badLesson);
  }
  final week = (item['week'] ?? item['parity'])
      ?.toString()
      .trim()
      .toLowerCase();
  return ImportLesson(
    weekday: weekday,
    period: period,
    starts: starts,
    ends: ends,
    subject: subject,
    subjectName: _str(item['name'], 60),
    teacher: _str(item['teacher'], 60),
    room: _str(item['room'], 40),
    parity: week == 'a' || week == 'b' ? week! : 'all',
    like: _str(item['like'], 60),
    // Without a subject the title is the subject (above); beside one it names the row.
    title: _str(item['subject'], 60) == null ? null : _str(item['title'], 40),
  );
}

String? _str(Object? v, int max) {
  if (v == null) return null;
  final s = v.toString().trim();
  return s.isEmpty ? null : _clip(s, max);
}

String _clip(String s, int max) => s.length <= max ? s : s.substring(0, max);

/// "1", 1, "1.", "1. Stunde", "P1", "Std 3" → the leading integer, 1–15.
int? _periodIndex(Object? v) {
  if (v == null) return null;
  if (v is num) {
    final n = v.toInt();
    return n == v && n >= 1 && n <= importMaxPeriods ? n : null;
  }
  final match = RegExp(r'(\d{1,2})').firstMatch(v.toString());
  if (match == null) return null;
  final n = int.parse(match.group(1)!);
  return n >= 1 && n <= importMaxPeriods ? n : null;
}

/// "08:00", "8:00", "8.00", "08.00 Uhr", "8h00" → a time; null when it is none.
TimeOfDay? parseClock(String text) {
  final match = RegExp(r'^\s*(\d{1,2})\s*[:.h]\s*(\d{2})')
      .firstMatch(text.trim().toLowerCase());
  if (match == null) return null;
  final h = int.parse(match.group(1)!);
  final m = int.parse(match.group(2)!);
  if (h > 23 || m > 59) return null;
  return TimeOfDay(hour: h, minute: m);
}

const _weekdays = <String, int>{
  // Numbers, German, English, French, Spanish; keys lowercased, accents stripped.
  'mo': 1, 'mon': 1, 'montag': 1, 'monday': 1,
  'lu': 1, 'lun': 1, 'lundi': 1, 'lunes': 1,
  'di': 2, 'die': 2, 'dienstag': 2, 'tu': 2, 'tue': 2, 'tues': 2,
  'tuesday': 2, 'ma': 2, 'mar': 2, 'mardi': 2, 'martes': 2,
  'mi': 3, 'mit': 3, 'mittwoch': 3, 'we': 3, 'wed': 3, 'wednesday': 3,
  'me': 3, 'mer': 3, 'mercredi': 3, 'mie': 3, 'miercoles': 3,
  'do': 4, 'don': 4, 'donnerstag': 4, 'th': 4, 'thu': 4, 'thur': 4,
  'thurs': 4, 'thursday': 4, 'je': 4, 'jeu': 4, 'jeudi': 4, 'ju': 4,
  'jue': 4, 'jueves': 4,
  'fr': 5, 'fre': 5, 'freitag': 5, 'fri': 5, 'friday': 5, 've': 5,
  'ven': 5, 'vendredi': 5, 'vi': 5, 'vie': 5, 'viernes': 5,
  'sa': 6, 'sam': 6, 'samstag': 6, 'sat': 6, 'saturday': 6, 'samedi': 6,
  'sab': 6, 'sabado': 6,
  'so': 7, 'son': 7, 'sonntag': 7, 'su': 7, 'sun': 7, 'sunday': 7,
  'dim': 7, 'dimanche': 7, 'dom': 7, 'domingo': 7,
};

/// A weekday from a number (1–7, Monday first) or a name or abbreviation in German,
/// English, French or Spanish ("Mo", "Mittwoch", "Thu", "mar", "mié."). Null otherwise.
int? parseWeekday(String text) {
  final t = foldText(text).replaceAll(RegExp(r'[.\s]+$'), '');
  if (t.isEmpty) return null;
  final n = int.tryParse(t);
  if (n != null) return n >= 1 && n <= 7 ? n : null;
  return _weekdays[t];
}

/// Lowercase without accents, trimmed: the key subjects and days are matched by.
String foldText(String s) {
  const from = 'äöüàáâãåçèéêëìíîïñòóôõùúûýÿœæß';
  const to = [
    'a',
    'o',
    'u',
    'a',
    'a',
    'a',
    'a',
    'a',
    'c',
    'e',
    'e',
    'e',
    'e',
    'i',
    'i',
    'i',
    'i',
    'n',
    'o',
    'o',
    'o',
    'o',
    'u',
    'u',
    'u',
    'y',
    'y',
    'oe',
    'ae',
    'ss',
  ];
  final buffer = StringBuffer();
  for (final rune in s.trim().toLowerCase().runes) {
    final ch = String.fromCharCode(rune);
    final i = from.indexOf(ch);
    buffer.write(i < 0 ? ch : to[i]);
  }
  return buffer.toString();
}

String _hm(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

String? _hmOrNull(TimeOfDay? t) => t == null ? null : _hm(t);

// ── resolution against the household ─────────────────────────────────────────────

/// The marks a sheet uses for "general teaching" instead of a subject's name: a cross, a
/// tick (U+2713, U+2714, U+2715, U+2717, U+2718 escaped below), a dot. The preview proposes
/// a name of its own for such a subject.
bool isGenericSubjectMark(String word) => const {
  'x',
  '×',
  '\u2717',
  '\u2715',
  '\u2718',
  '\u2713',
  '\u2714',
  '•',
}.contains(word.trim().toLowerCase());

/// What the parent decided about one subject the import would create ([NewSubject.key]):
/// other names, a look, leaving it out, or taking an existing subject instead. A subject
/// without a decision follows the scan's suggestion ([NewSubject.suggestedId]); one with a
/// decision and no [mapToSubjectId] is created.
class SubjectDecision {
  const SubjectDecision({
    this.shortName,
    this.name,
    this.tint,
    this.iconKey,
    this.skip = false,
    this.mapToSubjectId,
    this.choosingExisting = false,
  });

  /// Leave the subject and its lessons out.
  const SubjectDecision.skipped() : this(skip: true);

  /// Take the household's subject [subjectId]; it remembers the sheet's word.
  const SubjectDecision.mapTo(String subjectId)
    : this(mapToSubjectId: subjectId);

  /// The edited short name (at most 12 characters) and name (at most 60); null or blank
  /// keeps what the sheet had.
  final String? shortName;
  final String? name;

  /// One of [subjectTints]; null lets the import pick the least used.
  final String? tint;
  final String? iconKey;
  final bool skip;
  final String? mapToSubjectId;

  /// "Is an existing subject" was chosen, and with a null [mapToSubjectId] the subject is
  /// not chosen yet: the import waits for it ([NewSubject.pending]).
  final bool choosingExisting;

  SubjectDecision renamed({String? shortName, String? name}) => SubjectDecision(
    shortName: shortName ?? this.shortName,
    name: name ?? this.name,
    tint: tint,
    iconKey: iconKey,
    skip: skip,
    mapToSubjectId: mapToSubjectId,
    choosingExisting: choosingExisting,
  );

  SubjectDecision withLook({String? tint, String? iconKey}) => SubjectDecision(
    shortName: shortName,
    name: name,
    tint: tint ?? this.tint,
    iconKey: iconKey ?? this.iconKey,
    skip: skip,
    mapToSubjectId: mapToSubjectId,
    choosingExisting: choosingExisting,
  );

  /// Left out, or back in.
  SubjectDecision withSkip({required bool skip}) => SubjectDecision(
    shortName: shortName,
    name: name,
    tint: tint,
    iconKey: iconKey,
    skip: skip,
    mapToSubjectId: mapToSubjectId,
    choosingExisting: choosingExisting,
  );

  /// Taken as existing subject [subjectId]; null creates a new subject after all.
  SubjectDecision mappedTo(String? subjectId) => SubjectDecision(
    shortName: shortName,
    name: name,
    tint: tint,
    iconKey: iconKey,
    mapToSubjectId: subjectId,
  );
}

/// A subject the import would create, because nothing in the household matched, with what
/// the parent decided about it ([applySubjectDecisions]).
class NewSubject {
  const NewSubject({
    required this.key,
    required this.name,
    required this.shortName,
    required this.word,
    this.suggestedId,
    this.tint,
    this.iconKey,
    this.skip = false,
    this.mapToSubjectId,
    this.pending = false,
    this.isGeneric = false,
  });

  /// The folded short name, what the lessons refer to.
  final String key;
  final String name;
  final String shortName;

  /// The word as the sheet had it, remembered as an alias when the parent takes an existing
  /// subject instead.
  final String word;

  /// An existing subject the scan took this for ("HSU" for Sachunterricht), preselected in
  /// the preview.
  final String? suggestedId;

  /// The chosen tint and icon; null picks the least used tint and no icon.
  final String? tint;
  final String? iconKey;

  /// Left out: its lessons are not in [ResolvedImport.lessons].
  final bool skip;

  /// The existing subject its lessons were given to; they carry that id already.
  final String? mapToSubjectId;

  /// "Is an existing subject" was chosen but no subject yet: the import cannot be
  /// applied until one is chosen or the subject is decided otherwise.
  final bool pending;

  /// The sheet only marked the cell ("X"): general teaching, for which the preview
  /// proposes a name ([isGenericSubjectMark]).
  final bool isGeneric;

  /// Whether applying the import creates this subject.
  bool get willCreate => !skip && mapToSubjectId == null && !pending;
}

/// One cell ready for the grid: a period, and a subject that exists ([subjectId]) or is
/// about to ([newSubjectKey]), or, in a named slot, only the slot's name as [title].
class ResolvedLesson {
  const ResolvedLesson({
    required this.weekday,
    required this.period,
    required this.parity,
    this.subjectId,
    this.newSubjectKey,
    this.title,
    this.teacher,
    this.room,
  });

  final int weekday;
  final int period;
  final String parity;
  final String? subjectId;
  final String? newSubjectKey;

  /// A named slot's label; such a cell has no subject.
  final String? title;
  final String? teacher;
  final String? room;

  /// A cell of a named slot ("Ankunft"), no lesson.
  bool get isNamedSlot =>
      title != null && subjectId == null && newSubjectKey == null;
}

/// What the preview tells before the import is applied.
enum ImportWarningKind {
  /// Lessons with a clock time that matched no bell time: dropped.
  unmatchedTimes,

  /// Lessons in periods the bell times do not have: the bell times will be extended.
  periodsExtended,

  /// The payload's bell times differ from the school's: the school's are kept.
  periodsDiffer,

  /// The payload names a different school than the one chosen.
  schoolDiffers,
}

class ImportWarning {
  const ImportWarning(this.kind, {this.count = 0, this.detail});

  final ImportWarningKind kind;
  final int count;
  final String? detail;
}

class ResolvedImport {
  const ResolvedImport({
    required this.lessons,
    required this.newSubjects,
    required this.care,
    required this.periods,
    required this.warnings,
    required this.weekCycle,
  });

  final List<ResolvedLesson> lessons;

  /// Every subject the sheet has and the household does not, also the skipped ones and
  /// those taken as an existing subject.
  final List<NewSubject> newSubjects;
  final List<ImportCare> care;

  /// The school's bell times after the import: the existing ones, extended when the
  /// sheet has more periods than the school, or the slots given to [resolveImport]. Null
  /// when nothing changes.
  final List<PeriodRecord>? periods;
  final List<ImportWarning> warnings;
  final String weekCycle;

  /// The subject lessons, without the cells of named slots.
  int get lessonCount => lessons.where((l) => !l.isNamedSlot).length;
}

/// The household's subject a sheet's [word] means: by short name, then name, then a
/// remembered alias, all folded. Null when none does.
SubjectRecord? findSubject(Iterable<SubjectRecord> subjects, String? word) {
  if (word == null) return null;
  final key = foldText(word);
  if (key.isEmpty) return null;
  SubjectRecord? byName;
  SubjectRecord? byAlias;
  for (final s in subjects) {
    if (foldText(s.shortName) == key) return s;
    if (byName == null && foldText(s.name) == key) byName = s;
    if (byAlias == null && s.aliases.any((a) => foldText(a) == key)) {
      byAlias = s;
    }
  }
  return byName ?? byAlias;
}

/// One row while the slots of an import are put in order: times may still be open.
class _Row {
  _Row(
    this.kind, {
    this.start,
    this.end,
    this.label = '',
    this.weekdays = defaultSlotWeekdays,
    this.sheetIndex,
    this.anchor,
    this.fresh = false,
  });

  factory _Row.of(SlotDraft s) => _Row(
    s.kind,
    start: s.startMinutes,
    end: s.endMinutes,
    label: s.label,
    weekdays: s.weekdays,
  );

  final SlotKind kind;
  int? start;
  int? end;
  final String label;
  Set<int> weekdays;
  int? sheetIndex;

  /// For a row placed by the payload's `after`: the index it follows (0: the first row).
  final int? anchor;

  /// A lesson row the school did not have.
  final bool fresh;
}

/// The slots a wizard starts from when [import] lands in a school with the bell times
/// [existing] (none: a new school), by time: the payload's `periods` and `slots` as one
/// list of lessons, breaks and named slots. Each slot that stands for a row of the sheet
/// carries its [SlotDraft.sheetIndex] (the `period` its lessons name), which is how
/// [resolveImport] places the lessons.
///
/// The school's own times stay (the sheet's n-th lesson is the school's n-th, a named row
/// is the school's named slot of that label); rows the school does not have are added. A
/// school without slots takes the sheet's, or the starter template when the sheet shows
/// no lesson times. A row without times gets them from its place (`after`): it starts
/// where the row above ends, or ends where the first row starts, and lasts
/// [defaultSlotMinutes] unless the next row starts earlier; a new lesson follows the last
/// after a 5-minute break. A named row applies on the days the sheet marks in it, or on
/// every day of the sheet when it marks none.
List<SlotDraft> slotsForImport(
  TimetableImport import, {
  Iterable<PeriodRecord> existing = const [],
}) {
  final hasOwn = existing.isNotEmpty;
  final namedIndexes = {
    for (final s in import.slots)
      if (s.isNamed && s.index != null) s.index!,
  };
  final sheetTimes = {
    for (final p in import.periods)
      if (!namedIndexes.contains(p.index)) p.index: p,
  };
  final rows = [
    for (final s
        in hasOwn
            ? slotsFromPeriods(existing)
            : (sheetTimes.isEmpty ? defaultSlots() : const <SlotDraft>[]))
      _Row.of(s),
  ];

  // The lesson rows, 1 to the highest the sheet uses; a named row's index is no lesson.
  var top = 0;
  for (final l in import.lessons) {
    final p = l.period;
    if (p != null && !namedIndexes.contains(p) && p > top) top = p;
  }
  for (final p in sheetTimes.keys) {
    if (p > top) top = p;
  }
  final own = [
    for (final r in rows)
      if (r.kind == SlotKind.lesson) r,
  ];
  for (var n = 1; n <= top; n++) {
    if (n <= own.length) {
      own[n - 1].sheetIndex = n;
      continue;
    }
    final t = sheetTimes[n];
    rows.add(
      _Row(
        SlotKind.lesson,
        start: t == null ? null : minutesOf(t.starts),
        end: t == null ? null : minutesOf(t.ends),
        sheetIndex: n,
        fresh: true,
      ),
    );
  }

  // The named rows and the breaks, each behind the row the sheet has above it.
  final sheetDays = {for (final l in import.lessons) l.weekday};
  for (final s in import.slots) {
    // A school with slots of its own keeps its breaks.
    if (s.isBreak && hasOwn) continue;
    final start = s.starts == null ? null : minutesOf(s.starts!);
    var weekdays = defaultSlotWeekdays;
    if (s.isNamed) {
      final marked = {
        for (final l in import.lessons)
          if (l.isSlotMark &&
              (l.period != null
                  ? l.period == s.index
                  : start != null && (minutesOf(l.starts!) - start).abs() <= 5))
            l.weekday,
      };
      weekdays = marked.isNotEmpty
          ? marked
          : (sheetDays.isNotEmpty ? sheetDays : defaultSlotWeekdays);
      final label = foldText(s.label);
      final have = rows
          .where(
            (r) =>
                r.kind == SlotKind.named &&
                r.sheetIndex == null &&
                r.anchor == null &&
                foldText(r.label) == label,
          )
          .firstOrNull;
      if (have != null) {
        have
          ..sheetIndex = s.index
          ..weekdays = weekdays;
        continue;
      }
    }
    final row = _Row(
      s.isBreak ? SlotKind.pause : SlotKind.named,
      start: start,
      end: s.ends == null ? null : minutesOf(s.ends!),
      label: s.label,
      weekdays: weekdays,
      sheetIndex: s.index,
      anchor: s.after ?? 0,
    );
    // Behind the row it names and whatever was already put behind that one.
    var at = 0;
    if (s.after != null) {
      final above = rows.indexWhere((r) => r.sheetIndex == s.after);
      at = above < 0 ? rows.length : above + 1;
    }
    while (at < rows.length && rows[at].anchor == row.anchor) {
      at++;
    }
    rows.insert(at, row);
  }

  // Times for the rows that have none.
  int? nextStart(int from) {
    for (var i = from; i < rows.length; i++) {
      if (rows[i].start != null) return rows[i].start;
    }
    return null;
  }

  int minutes(_Row r) => defaultSlotMinutes(r.kind);
  final first = rows.indexWhere((r) => r.start != null);
  if (first < 0 && rows.isNotEmpty) rows.first.start = 8 * 60;
  for (var i = first - 1; i >= 0; i--) {
    rows[i]
      ..end = rows[i + 1].start
      ..start = rows[i + 1].start! - minutes(rows[i]);
  }
  final gaps = <(int, int)>[];
  final namesBreaks = hasOwn || import.slots.any((s) => s.isBreak);
  for (var i = 0; i < rows.length; i++) {
    final r = rows[i];
    final before = i == 0 ? null : rows[i - 1];
    if (r.start == null) {
      final pause = r.fresh && before != null && before.kind == SlotKind.lesson;
      r.start = before!.end! + (pause ? 5 : 0);
    }
    if (r.end == null || r.end! <= r.start!) {
      final next = nextStart(i + 1);
      final end = r.start! + minutes(r);
      r.end = next != null && next > r.start! && next < end ? next : end;
    }
    final gap = before == null ? 0 : r.start! - before.end!;
    if (r.fresh && !namesBreaks && gap > 0 && gap <= 30) {
      gaps.add((before!.end!, r.start!));
    }
  }

  TimeOfDay at(int m) {
    final c = m.clamp(0, 23 * 60 + 59);
    return TimeOfDay(hour: c ~/ 60, minute: c % 60);
  }

  return sortSlots([
    for (final r in rows)
      SlotDraft(
        kind: r.kind,
        starts: at(r.start!),
        ends: at(r.end!),
        label: r.label,
        weekdays: r.weekdays,
        sheetIndex: r.sheetIndex,
      ),
    for (final (from, to) in gaps)
      SlotDraft.pause(starts: at(from), ends: at(to)),
  ]);
}

/// [resolved] with the parent's [decisions] carried out: a skipped subject loses its
/// lessons, a subject taken as an existing one gives them to it, an edited one shows its
/// new names. Without a decision a subject follows the scan's suggestion. Applying the
/// same decisions twice changes nothing more.
ResolvedImport applySubjectDecisions(
  ResolvedImport resolved,
  Map<String, SubjectDecision> decisions,
) {
  String? text(String? edited, int max) {
    final t = edited?.trim() ?? '';
    return t.isEmpty ? null : _clip(t, max);
  }

  final subjects = <String, NewSubject>{};
  for (final s in resolved.newSubjects) {
    final d = decisions[s.key];
    if (d == null) {
      subjects[s.key] = s.skip || s.mapToSubjectId != null
          ? s
          : NewSubject(
              key: s.key,
              name: s.name,
              shortName: s.shortName,
              word: s.word,
              suggestedId: s.suggestedId,
              tint: s.tint,
              iconKey: s.iconKey,
              mapToSubjectId: s.suggestedId,
              isGeneric: s.isGeneric,
            );
      continue;
    }
    subjects[s.key] = NewSubject(
      key: s.key,
      name: text(d.name, 60) ?? s.name,
      shortName: text(d.shortName, 12) ?? s.shortName,
      word: s.word,
      suggestedId: s.suggestedId,
      tint: subjectTints.contains(d.tint) ? d.tint : s.tint,
      iconKey: text(d.iconKey, 40) ?? s.iconKey,
      skip: d.skip,
      mapToSubjectId: d.skip ? null : d.mapToSubjectId,
      pending: !d.skip && d.choosingExisting && d.mapToSubjectId == null,
      isGeneric: s.isGeneric,
    );
  }
  final lessons = <ResolvedLesson>[];
  for (final l in resolved.lessons) {
    final s = subjects[l.newSubjectKey];
    if (s == null) {
      lessons.add(l);
    } else if (s.skip) {
      continue;
    } else if (s.mapToSubjectId != null) {
      lessons.add(
        ResolvedLesson(
          weekday: l.weekday,
          period: l.period,
          parity: l.parity,
          subjectId: s.mapToSubjectId,
          teacher: l.teacher,
          room: l.room,
        ),
      );
    } else {
      lessons.add(l);
    }
  }
  return ResolvedImport(
    lessons: lessons,
    newSubjects: subjects.values.toList(),
    care: resolved.care,
    periods: resolved.periods,
    warnings: resolved.warnings,
    weekCycle: resolved.weekCycle,
  );
}

/// The cells [slots]' named slots put into a timetable: one per weekday the slot applies
/// to, on the slot's index, with its label as the title and no subject.
List<ResolvedLesson> namedSlotCells(Iterable<NumberedSlot> slots) => [
  for (final n in slots)
    if (n.slot.isNamed && n.period.label != null)
      for (final day in n.slot.weekdays.toList()..sort())
        if (day >= 1 && day <= 7)
          ResolvedLesson(
            weekday: day,
            period: n.period.index,
            parity: 'all',
            title: _clip(n.period.label!, 60),
          ),
];

/// Matches [import]'s subjects to [subjects] (short name first, then name, then the
/// remembered aliases, folded) and its lessons to [periods] (by index, or by start time
/// within five minutes).
///
/// With [slots] (the wizard's edited list, see [slotsForImport]) the lessons are placed
/// in those instead: by the sheet row a slot stands for, or by start time; the result's
/// periods are the numbered slots, and every named slot adds its cells. Without, the
/// school's bell times stay and are only extended.
///
/// With [decisions] (also an empty map) the parent's choices about new subjects are
/// carried out ([applySubjectDecisions]); without, every new subject is listed untouched.
ResolvedImport resolveImport(
  TimetableImport import, {
  required List<SubjectRecord> subjects,
  required List<PeriodRecord> periods,
  required String schoolId,
  String? schoolName,
  List<SlotDraft>? slots,
  Map<String, SubjectDecision>? decisions,
}) {
  final namedRows = {
    for (final s in import.slots)
      if (s.isNamed && s.index != null) s.index!,
  };
  final lessonPeriods = periods.where(isLessonPeriod).toList()
    ..sort((a, b) => a.index.compareTo(b.index));
  final numbered = slots == null
      ? null
      : numberSlotDrafts(slots, schoolId: schoolId, existing: periods);
  final newSubjects = <String, NewSubject>{};
  final out = <ResolvedLesson>[];
  var unmatchedTimes = 0;
  var maxPeriod = 0;

  /// The index the lesson lands on; null when it has no place (a time no slot has, a
  /// break) or is no lesson (the mark that a named slot applies that day).
  int? place(ImportLesson l) {
    final start = l.starts == null ? null : minutesOf(l.starts!);
    if (numbered != null) {
      NumberedSlot? hit;
      if (l.period != null) {
        hit = numbered.where((n) => n.slot.sheetIndex == l.period).firstOrNull;
      } else {
        final near = numbered
            .where((n) => (n.slot.startMinutes - start!).abs() <= 5)
            .toList();
        hit =
            near.where((n) => n.slot.isLesson).firstOrNull ?? near.firstOrNull;
      }
      if (hit == null || hit.slot.isBreak) {
        // A mark for a slot that is gone needs no word; a lesson without a place does.
        if (!l.isSlotMark) unmatchedTimes++;
        return null;
      }
      // The mark is the slot's weekday (slotsForImport), not a subject "X".
      if (l.isSlotMark && hit.slot.isNamed) return null;
      return hit.period.index;
    }
    // Without slots a named row has no place: it never extends the bell times.
    if (l.isSlotMark) return null;
    if (l.period != null) {
      if (namedRows.contains(l.period)) {
        unmatchedTimes++;
        return null;
      }
      return l.period;
    }
    final hit = lessonPeriods
        .where((p) => (minutesOf(p.starts) - start!).abs() <= 5)
        .firstOrNull;
    if (hit == null) unmatchedTimes++;
    return hit?.index;
  }

  for (final l in import.lessons) {
    final period = place(l);
    if (period == null) continue;
    if (period > maxPeriod) maxPeriod = period;
    final key = foldText(l.subject);
    final existing =
        findSubject(subjects, l.subject) ??
        findSubject(subjects, l.subjectName);
    String? newKey;
    if (existing == null) {
      newKey = key;
      newSubjects.putIfAbsent(
        key,
        () => NewSubject(
          key: key,
          name: l.subjectName ?? l.subject,
          shortName: _clip(l.subject, 12),
          word: l.subject,
          suggestedId: findSubject(subjects, l.like)?.id,
          isGeneric: l.subjectName == null && isGenericSubjectMark(l.subject),
        ),
      );
    }
    out.add(
      ResolvedLesson(
        weekday: l.weekday,
        period: period,
        parity: l.parity,
        subjectId: existing?.id,
        newSubjectKey: newKey,
        teacher: l.teacher,
        room: l.room,
      ),
    );
  }

  final warnings = <ImportWarning>[];
  if (unmatchedTimes > 0) {
    warnings.add(
      ImportWarning(ImportWarningKind.unmatchedTimes, count: unmatchedTimes),
    );
  }
  if (schoolName != null &&
      import.school != null &&
      foldText(import.school!) != foldText(schoolName)) {
    warnings.add(
      ImportWarning(ImportWarningKind.schoolDiffers, detail: import.school),
    );
  }

  List<PeriodRecord>? changed;
  if (numbered != null) {
    // A named slot's cell gives way to a lesson the sheet wrote into that slot.
    final used = {for (final l in out) (l.weekday, l.period)};
    out.addAll(
      namedSlotCells(numbered)
          .where((c) => !used.contains((c.weekday, c.period))),
    );
    final after = [for (final n in numbered) n.period];
    if (!samePeriods(periods, after)) changed = after;
  } else {
    final sheetLessons = [
      for (final p in import.periods)
        if (!namedRows.contains(p.index)) p,
    ];
    final have = lessonPeriods.isEmpty ? 0 : lessonPeriods.last.index;
    if (maxPeriod > have) {
      changed = extendPeriods(
        periods,
        schoolId: schoolId,
        upTo: maxPeriod,
        sheet: sheetLessons,
      );
      warnings.add(
        ImportWarning(
          ImportWarningKind.periodsExtended,
          count: maxPeriod - have,
        ),
      );
    } else if (sheetLessons.isNotEmpty &&
        _periodsDiffer(sheetLessons, periods)) {
      warnings.add(const ImportWarning(ImportWarningKind.periodsDiffer));
    }
  }

  final resolved = ResolvedImport(
    lessons: out,
    newSubjects: newSubjects.values.toList(),
    care: import.care,
    periods: changed,
    warnings: warnings,
    weekCycle: import.effectiveCycle,
  );
  return decisions == null
      ? resolved
      : applySubjectDecisions(resolved, decisions);
}

bool _periodsDiffer(List<ImportPeriod> sheet, List<PeriodRecord> periods) {
  for (final p in sheet) {
    final own = periods
        .where((x) => isLessonPeriod(x) && x.index == p.index)
        .firstOrNull;
    if (own == null) return true;
    if (minutesOf(own.starts) != minutesOf(p.starts) ||
        minutesOf(own.ends) != minutesOf(p.ends)) {
      return true;
    }
  }
  return false;
}

/// [periods] with lessons added up to index [upTo]: from the sheet's bell times where
/// it names them, else 45 minutes after a 5-minute break, continuing the last lesson.
/// Named slots keep their indexes, so the lessons never grow into them.
List<PeriodRecord> extendPeriods(
  List<PeriodRecord> periods, {
  required String schoolId,
  required int upTo,
  List<ImportPeriod> sheet = const [],
}) {
  final out = sortPeriods(periods);
  var last = 0;
  var limit = maxSlotIndex;
  for (final p in out) {
    if (isLessonPeriod(p) && p.index > last) last = p.index;
    if (isNamedPeriod(p) && p.index <= limit) limit = p.index - 1;
  }
  final breaks = {
    for (final p in out)
      if (p.isBreak) p.index,
  };
  var end = out.isEmpty ? 8 * 60 : minutesOf(out.last.ends);
  TimeOfDay at(int m) => TimeOfDay(hour: (m ~/ 60) % 24, minute: m % 60);
  while (last < upTo && last < limit) {
    last++;
    final named = sheet.where((p) => p.index == last).firstOrNull;
    final starts = named?.starts ?? at(end + (out.isEmpty ? 0 : 5));
    final ends = named?.ends ?? at(minutesOf(starts) + 45);
    if (out.isNotEmpty &&
        last > 1 &&
        minutesOf(starts) > end &&
        breaks.add(last - 1)) {
      out.add(
        PeriodRecord(
          schoolId: schoolId,
          index: last - 1,
          starts: at(end),
          ends: starts,
          kind: 'break',
        ),
      );
    }
    out.add(
      PeriodRecord(
        schoolId: schoolId,
        index: last,
        starts: starts,
        ends: ends,
        kind: 'lesson',
      ),
    );
    end = minutesOf(ends);
  }
  return out;
}

/// The next tint for a subject the import creates: the least used one, ties in order.
String nextSubjectTint(Iterable<SubjectRecord> existing, int offset) {
  final counts = {for (final t in subjectTints) t: 0};
  for (final s in existing) {
    counts.update(s.tint, (n) => n + 1, ifAbsent: () => 0);
  }
  final least = counts.values.reduce((a, b) => a < b ? a : b);
  final candidates = [
    for (final t in subjectTints)
      if (counts[t] == least) t,
  ];
  return candidates[offset % candidates.length];
}
