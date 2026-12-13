import 'package:flutter/foundation.dart' show immutable;
import 'package:wuselwall/features/school/domain/school_models.dart';
import 'package:wuselwall/features/school/domain/slots.dart';
import 'package:wuselwall/features/school/domain/timetable_import.dart';

/// The guided timetable setup (issue #388): the wizard's whole state as one value
/// ([TimetableSetupDraft]) and what applying it would write ([SetupPlan]). Nothing here
/// talks to the server; `TimetableSetupWriter` carries a plan out.

/// The timetable of [childId] at [schoolId] the setup continues: the one of [termId]
/// when given, else the one valid latest. Null when the child has none there.
TimetableRecord? setupTimetable(
  SchoolData data, {
  required String? childId,
  required String? schoolId,
  String? termId,
}) {
  if (childId == null || schoolId == null) return null;
  final own = [
    for (final t in data.timetables)
      if (t.profileId == childId && t.schoolId == schoolId) t,
  ]..sort((a, b) => b.validFrom.compareTo(a.validFrom));
  if (termId != null) return own.where((t) => t.termId == termId).firstOrNull;
  return own.firstOrNull;
}

/// The slots the wizard shows first: with an [import] the sheet laid over the school's
/// bell times ([slotsForImport]); by hand the school's own slots, a named slot applying
/// on the days the child's timetable already has it; the starter template for a school
/// without slots ([schoolId] null: a new school).
List<SlotDraft> initialSetupSlots(
  SchoolData data, {
  String? schoolId,
  String? childId,
  TimetableImport? import,
}) {
  final periods = [
    for (final p in data.periods)
      if (schoolId != null && p.schoolId == schoolId) p,
  ];
  if (import != null) return slotsForImport(import, existing: periods);
  if (periods.isEmpty) return defaultSlots();
  final timetable = setupTimetable(data, childId: childId, schoolId: schoolId);
  return slotsFromPeriods(
    periods,
    lessons: timetable == null
        ? null
        : data.lessons.where((l) => l.timetableId == timetable.id),
  );
}

/// The wizard's state. Immutable: every change answers a new draft.
@immutable
class TimetableSetupDraft {
  const TimetableSetupDraft({
    this.childId,
    this.schoolId,
    this.newSchoolName,
    this.import,
    this.unplaced = 0,
    this.slots = const [],
    this.slotsEdited = false,
    this.decisions = const {},
  });

  /// A draft for [childId] at [schoolId] (null: a school still to be named), by hand or
  /// from [import], with the slots proposed for it.
  factory TimetableSetupDraft.start(
    SchoolData data, {
    String? childId,
    String? schoolId,
    TimetableImport? import,
    int unplaced = 0,
  }) => TimetableSetupDraft(
    childId: childId,
    schoolId: schoolId,
    import: import,
    unplaced: unplaced,
    slots: initialSetupSlots(
      data,
      schoolId: schoolId,
      childId: childId,
      import: import,
    ),
  );

  /// The child the timetable is for.
  final String? childId;

  /// An existing school, or null with [newSchoolName] for one the setup creates.
  final String? schoolId;
  final String? newSchoolName;

  /// The sheet that was read (a scan, pasted text, a proposal); null when the family
  /// enters the timetable by hand.
  final TimetableImport? import;

  /// From a scan: text pieces that fit no cell.
  final int unplaced;

  /// The school's slots as they will be after the setup, in any order.
  final List<SlotDraft> slots;

  /// Whether someone changed [slots]: then choosing another child keeps them.
  final bool slotsEdited;

  /// The decisions about the subjects the import would create, by [NewSubject.key].
  final Map<String, SubjectDecision> decisions;

  bool get isImport => import != null;
  bool get isNewSchool => schoolId == null;

  TimetableSetupDraft _copy({
    String? childId,
    List<SlotDraft>? slots,
    bool? slotsEdited,
    Map<String, SubjectDecision>? decisions,
  }) => TimetableSetupDraft(
    childId: childId ?? this.childId,
    schoolId: schoolId,
    newSchoolName: newSchoolName,
    import: import,
    unplaced: unplaced,
    slots: slots ?? this.slots,
    slotsEdited: slotsEdited ?? this.slotsEdited,
    decisions: decisions ?? this.decisions,
  );

  /// Another child. Slots nobody edited are proposed again (a named slot's days follow
  /// the child's own timetable).
  TimetableSetupDraft withChild(String childId, SchoolData data) => _copy(
    childId: childId,
    slots: slotsEdited
        ? null
        : initialSetupSlots(
            data,
            schoolId: schoolId,
            childId: childId,
            import: import,
          ),
  );

  /// An existing school: its slots replace the draft's.
  TimetableSetupDraft withSchool(String schoolId, SchoolData data) =>
      TimetableSetupDraft(
        childId: childId,
        schoolId: schoolId,
        import: import,
        unplaced: unplaced,
        slots: initialSetupSlots(
          data,
          schoolId: schoolId,
          childId: childId,
          import: import,
        ),
        decisions: decisions,
      );

  /// A school the setup creates (a kindergarten is a school of its own). Coming from an
  /// existing school the slots start over; while naming the new one they stay.
  TimetableSetupDraft withNewSchool(String name, SchoolData data) =>
      TimetableSetupDraft(
        childId: childId,
        newSchoolName: name,
        import: import,
        unplaced: unplaced,
        slots: isNewSchool
            ? slots
            : initialSetupSlots(data, childId: childId, import: import),
        slotsEdited: isNewSchool && slotsEdited,
        decisions: decisions,
      );

  /// Another source: a sheet, or null for "by hand". Slots and decisions start over.
  TimetableSetupDraft withImport(
    TimetableImport? import,
    SchoolData data, {
    int unplaced = 0,
  }) => TimetableSetupDraft(
    childId: childId,
    schoolId: schoolId,
    newSchoolName: newSchoolName,
    import: import,
    unplaced: import == null ? 0 : unplaced,
    slots: initialSetupSlots(
      data,
      schoolId: schoolId,
      childId: childId,
      import: import,
    ),
  );

  TimetableSetupDraft withSlots(List<SlotDraft> slots) =>
      _copy(slots: List.unmodifiable(slots), slotsEdited: true);

  /// [slot] in place of the one at [position].
  TimetableSetupDraft withSlotAt(int position, SlotDraft slot) =>
      withSlots([for (final (i, s) in slots.indexed) i == position ? slot : s]);

  TimetableSetupDraft withSlotAdded(SlotDraft slot) =>
      withSlots([...slots, slot]);

  TimetableSetupDraft withoutSlotAt(int position) => withSlots([
    for (final (i, s) in slots.indexed)
      if (i != position) s,
  ]);

  /// The decision about new subject [key]; null takes it back (the suggestion applies).
  TimetableSetupDraft withDecision(String key, SubjectDecision? decision) =>
      _copy(
        decisions: Map.unmodifiable({
          for (final e in decisions.entries)
            if (e.key != key) e.key: e.value,
          key: ?decision,
        }),
      );
}

/// What a change of the school's slots does to one other timetable of that school.
@immutable
class SlotImpact {
  const SlotImpact({
    required this.timetableId,
    required this.profileId,
    required this.moved,
    required this.lost,
    this.lessons,
  });

  final String timetableId;
  final String profileId;

  /// Lessons whose slot got another index: they follow it, when [lessons] is written.
  final int moved;

  /// Lessons whose slot is gone (no slot starts at their time any more): they stay in the
  /// timetable but show no time, or are left out where another slot took their index.
  final int lost;

  /// The timetable's whole grid with the lessons on their slots' new indexes; null when
  /// nothing has to be rewritten.
  final List<LessonRecord>? lessons;
}

/// What applying a draft writes.
@immutable
class SetupPlan {
  const SetupPlan({
    required this.childId,
    required this.schoolId,
    required this.isImport,
    required this.resolved,
    required this.periods,
    this.current,
    this.keptLessons = const [],
    this.slotIssues = const [],
    this.impacts = const [],
    this.replacedLessons = 0,
  });

  /// The plan of an import already resolved against a school's bell times (the preview
  /// without the wizard): they change only when [resolved] says so.
  factory SetupPlan.ofImport(
    ResolvedImport resolved, {
    required String childId,
    required String schoolId,
    required List<PeriodRecord> periods,
    TimetableRecord? current,
  }) => SetupPlan(
    childId: childId,
    schoolId: schoolId,
    isImport: true,
    resolved: resolved,
    periods: resolved.periods ?? periods,
    current: current,
  );

  final String? childId;

  /// Null: the school is created first.
  final String? schoolId;
  final bool isImport;

  /// The cells that will be written (subject lessons and named-slot cells), the subjects
  /// with their decisions, the care rows, the warnings. Its `periods` are the school's
  /// slots to write, null when they stay as they are.
  final ResolvedImport resolved;

  /// The school's slots after the setup, by time.
  final List<PeriodRecord> periods;

  /// The child's timetable that is continued (its id, class and validity); null creates
  /// one.
  final TimetableRecord? current;

  /// By hand: the lessons of [current] that stay, on their slots' new indexes. An import
  /// replaces the grid, so there are none.
  final List<LessonRecord> keptLessons;

  /// What keeps the slots from being saved ([validateSlots], positions in the draft).
  final List<SlotIssue> slotIssues;

  /// The other timetables of the school whose lessons sit on slots that changed.
  final List<SlotImpact> impacts;

  /// An import: how many lessons of [current] it replaces.
  final int replacedLessons;

  /// Whether the school's slots are written: always for a new school.
  bool get writesSlots => schoolId == null || resolved.periods != null;

  /// Lessons of other timetables that lose their slot.
  int get lostLessons => impacts.fold(0, (n, i) => n + i.lost);

  /// Lessons of other timetables that move with their slot.
  int get movedLessons => impacts.fold(0, (n, i) => n + i.moved);

  bool get canWrite => childId != null && slotIssues.isEmpty;
}

/// What applying [draft] would write, against the household's [data]. [termId] is the
/// term the timetable lands in, when it exists already: the child's timetable of that
/// term is continued (by hand) or replaced (an import).
SetupPlan planSetup(
  TimetableSetupDraft draft,
  SchoolData data, {
  String? termId,
}) {
  final schoolId = draft.schoolId;
  final school = data.schools.where((s) => s.id == schoolId).firstOrNull;
  final before = [
    for (final p in data.periods)
      if (schoolId != null && p.schoolId == schoolId) p,
  ];
  final numbered = numberSlotDrafts(
    draft.slots,
    schoolId: schoolId ?? '',
    existing: before,
  );
  final after = [for (final n in numbered) n.period];
  final same = samePeriods(before, after);
  final changes = periodChanges(before, after);
  final current = termId == null
      ? null
      : setupTimetable(
          data,
          childId: draft.childId,
          schoolId: schoolId,
          termId: termId,
        );
  final currentLessons = [
    for (final l in data.lessons)
      if (current != null && l.timetableId == current.id) l,
  ];

  final ResolvedImport resolved;
  var kept = const <LessonRecord>[];
  if (draft.import case final import?) {
    resolved = resolveImport(
      import,
      subjects: data.subjects,
      periods: before,
      schoolId: schoolId ?? '',
      schoolName: school?.name,
      slots: draft.slots,
      decisions: draft.decisions,
    );
  } else {
    // By hand: the grid keeps its lessons; only the named slots' cells are set anew.
    final namedBefore = {
      for (final p in before)
        if (isNamedPeriod(p)) p.index,
    };
    final lessons = [
      for (final l in currentLessons)
        if (!(l.kind == 'lesson' &&
            l.subjectId == null &&
            namedBefore.contains(l.periodIndex)))
          l,
    ];
    kept = renumberLessons(lessons, changes.moved) ?? lessons;
    final used = {
      for (final l in kept)
        if (l.periodIndex != null && l.kind == 'lesson')
          (l.weekday, l.periodIndex!),
    };
    resolved = ResolvedImport(
      lessons: [
        for (final c in namedSlotCells(numbered))
          if (!used.contains((c.weekday, c.period))) c,
      ],
      newSubjects: const [],
      care: const [],
      periods: same ? null : after,
      warnings: const [],
      weekCycle: current?.weekCycle ?? 'weekly',
    );
  }

  final impacts = <SlotImpact>[];
  if (!changes.isEmpty) {
    for (final t in data.timetables) {
      if (t.schoolId != schoolId || t.id == current?.id) continue;
      final lessons = [
        for (final l in data.lessons)
          if (l.timetableId == t.id) l,
      ];
      final moved = lessons
          .where(
            (l) =>
                changes.moved[l.periodIndex] != null &&
                changes.moved[l.periodIndex] != l.periodIndex,
          )
          .length;
      final lost = lessons
          .where((l) => changes.gone.contains(l.periodIndex))
          .length;
      if (moved == 0 && lost == 0) continue;
      impacts.add(
        SlotImpact(
          timetableId: t.id,
          profileId: t.profileId,
          moved: moved,
          lost: lost,
          lessons: renumberLessons(lessons, changes.moved),
        ),
      );
    }
  }

  return SetupPlan(
    childId: draft.childId,
    schoolId: schoolId,
    isImport: draft.isImport,
    resolved: resolved,
    periods: after,
    current: current,
    keptLessons: kept,
    slotIssues: validateSlots(draft.slots),
    impacts: impacts,
    replacedLessons: draft.isImport ? currentLessons.length : 0,
  );
}

/// The words of the sheet that the app took for one of the household's subjects without
/// asking (short name, name, remembered word), each with that subject: "Mu" for Musik. Only
/// subjects some lesson of [resolved] is on; each pair once, in the sheet's order. The
/// overview lists them so the parent sees what was matched by itself.
List<({String word, SubjectRecord subject})> recognisedSubjects(
  ResolvedImport resolved,
  TimetableImport import,
  List<SubjectRecord> subjects,
) {
  final used = {
    for (final l in resolved.lessons)
      if (l.subjectId != null && l.newSubjectKey == null) l.subjectId!,
  };
  final seen = <String>{};
  final out = <({String word, SubjectRecord subject})>[];
  for (final l in import.lessons) {
    if (l.isSlotMark) continue;
    final found =
        findSubject(subjects, l.subject) ??
        findSubject(subjects, l.subjectName);
    if (found == null || !used.contains(found.id)) continue;
    if (seen.add('${foldText(l.subject)}|${found.id}')) {
      out.add((word: l.subject, subject: found));
    }
  }
  return out;
}
