import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/school/application/timetable_setup_writer.dart';
import 'package:wuselwall/features/school/domain/school_models.dart';
import 'package:wuselwall/features/school/domain/slots.dart';
import 'package:wuselwall/features/school/domain/timetable_import.dart';
import 'package:wuselwall/features/school/domain/timetable_setup.dart';

/// The guided timetable setup (issue #388) as a sequence of screens: who and where, how,
/// the slots one by one, their overview, the new subjects one by one, the overview. This
/// file holds where the wizard stands and what it has decided; the screens only show it.

/// What the wizard opens on: a child, a school, and an import already read (a scan, a
/// pasted text) when it comes from there.
@immutable
class TimetableSetupArgs {
  const TimetableSetupArgs({
    this.childId,
    this.schoolId,
    this.import,
    this.unplaced = 0,
  });

  final String? childId;
  final String? schoolId;
  final TimetableImport? import;

  /// From a scan: text pieces that fit no cell.
  final int unplaced;
}

/// The screens of the wizard, in their order.
enum SetupStage {
  /// The child, and the school or kindergarten.
  who,

  /// By hand, a photo or PDF, pasted text. Skipped when the wizard opens with an import.
  how,

  /// What a slot is and the proposed ones at a glance.
  slotsIntro,

  /// One slot ([SetupWizardState.slotAt]).
  slot,

  /// The whole day.
  slotOverview,

  /// One new subject ([SetupWizardState.subjectAt]).
  subject,

  /// Everything that will be written.
  overview,
}

/// The way in chosen on [SetupStage.how].
enum SetupWay { hand, photo, text }

/// One place in the wizard: a stage, and for [SetupStage.slot] and [SetupStage.subject]
/// which one.
typedef SetupPlace = ({SetupStage stage, int slot, int subject});

SetupPlace _at(SetupStage stage, {int slot = 0, int subject = 0}) =>
    (stage: stage, slot: slot, subject: subject);

/// The wizard's whole state.
@immutable
class SetupWizardState {
  const SetupWizardState({
    required this.draft,
    required this.place,
    this.history = const [],
    this.schoolChosen = false,
    this.childExplicit = false,
    this.schoolExplicit = false,
    this.howChosen = false,
    this.way,
    this.importGiven = false,
    this.dirty = false,
    this.writing = false,
    this.failed,
    this.request,
    this.resume = const SetupProgress(),
    this.done,
  });

  final TimetableSetupDraft draft;
  final SetupPlace place;

  /// The places before this one, for Back.
  final List<SetupPlace> history;

  /// Whether a school (or "another school") was chosen; with [TimetableSetupDraft.schoolId]
  /// null it is the new one.
  final bool schoolChosen;

  /// Whether the child (the school) was asked for when the wizard opened or chosen by a
  /// person on step 1: a sheet that names another one is then ignored (with a notice),
  /// otherwise the sheet's choice is taken ([TimetableSetupNotifier.chooseImport]).
  final bool childExplicit;
  final bool schoolExplicit;

  /// Whether the way in was chosen on [SetupStage.how].
  final bool howChosen;

  /// Which way that was; null when the wizard opened with an import.
  final SetupWay? way;

  /// The wizard opened with an import: [SetupStage.how] is not shown.
  final bool importGiven;

  /// Something was entered or chosen: leaving asks first.
  final bool dirty;
  final bool writing;
  final SetupFailed? failed;

  /// The last write, kept for a retry.
  final SetupWrite? request;

  /// What a failed write left written: the next write continues from it, so nothing is
  /// created twice. Changes after the failure make it forget what they touch.
  final SetupProgress resume;
  final SetupDone? done;

  SetupStage get stage => place.stage;
  int get slotAt => place.slot;
  int get subjectAt => place.subject;

  /// The new school is chosen (its name may still be empty).
  bool get newSchoolChosen => schoolChosen && draft.schoolId == null;

  /// Step 1 is complete: a child, and a school or a named new one.
  bool get whoComplete =>
      draft.childId != null &&
      (draft.schoolId != null ||
          (newSchoolChosen &&
              (draft.newSchoolName?.trim().isNotEmpty ?? false)));

  SetupWizardState copyWith({
    TimetableSetupDraft? draft,
    SetupPlace? place,
    List<SetupPlace>? history,
    bool? schoolChosen,
    bool? childExplicit,
    bool? schoolExplicit,
    bool? howChosen,
    SetupWay? way,
    bool? dirty,
    bool? writing,
    SetupFailed? Function()? failed,
    SetupWrite? Function()? request,
    SetupProgress? resume,
    SetupDone? Function()? done,
  }) => SetupWizardState(
    draft: draft ?? this.draft,
    place: place ?? this.place,
    history: history ?? this.history,
    schoolChosen: schoolChosen ?? this.schoolChosen,
    childExplicit: childExplicit ?? this.childExplicit,
    schoolExplicit: schoolExplicit ?? this.schoolExplicit,
    howChosen: howChosen ?? this.howChosen,
    way: way ?? this.way,
    importGiven: importGiven,
    dirty: dirty ?? this.dirty,
    writing: writing ?? this.writing,
    failed: failed == null ? this.failed : failed(),
    request: request == null ? this.request : request(),
    resume: resume ?? this.resume,
    done: done == null ? this.done : done(),
  );
}

/// The positions of [slots] in the order of the day.
List<int> slotOrder(List<SlotDraft> slots) {
  final indexed = slots.indexed.toList()
    ..sort((a, b) {
      final start = a.$2.startMinutes.compareTo(b.$2.startMinutes);
      if (start != 0) return start;
      final end = a.$2.endMinutes.compareTo(b.$2.endMinutes);
      return end != 0 ? end : a.$1.compareTo(b.$1);
    });
  return [for (final e in indexed) e.$1];
}

/// The number a lesson at [position] has among the lessons of [slots], by time (1 for
/// the first); 0 for a break or a named slot.
int lessonNumber(List<SlotDraft> slots, int position) {
  if (!slots[position].isLesson) return 0;
  var n = 0;
  for (final p in slotOrder(slots)) {
    if (slots[p].isLesson) n++;
    if (p == position) return n;
  }
  return 0;
}

/// The child a wizard starts with: the one asked for, else the one the sheet names, else
/// the only child without a timetable, else the only child.
String? preselectChild({
  required List<({String id, String name})> children,
  required SchoolData data,
  String? asked,
  String? named,
}) {
  if (asked != null && children.any((c) => c.id == asked)) return asked;
  if (named != null) {
    final key = foldText(named);
    final match = children.where((c) => foldText(c.name) == key).firstOrNull;
    if (match != null) return match.id;
  }
  final without = [
    for (final c in children)
      if (!data.timetables.any((t) => t.profileId == c.id)) c,
  ];
  if (without.length == 1) return without.single.id;
  if (children.length == 1) return children.single.id;
  return null;
}

/// The school a wizard starts with: the one asked for, else the one the sheet names, else
/// the school of the child's latest timetable, else the only school. Null when nothing
/// says which.
String? preselectSchool({
  required SchoolData data,
  String? asked,
  String? childId,
  String? named,
}) {
  if (asked != null && data.schools.any((s) => s.id == asked)) return asked;
  if (named != null) {
    final key = foldText(named);
    final match = data.schools.where((s) => foldText(s.name) == key);
    if (match.isNotEmpty) return match.first.id;
  }
  if (childId != null) {
    final own = [
      for (final t in data.timetables)
        if (t.profileId == childId) t,
    ]..sort((a, b) => b.validFrom.compareTo(a.validFrom));
    final id = own.firstOrNull?.schoolId;
    if (id != null && data.schools.any((s) => s.id == id)) return id;
  }
  if (data.schools.length == 1) return data.schools.single.id;
  return null;
}

/// The household's child [name] names, by the same folded comparison the setup has
/// always used; null when none does.
String? childNamed(List<({String id, String name})> children, String? name) {
  if (name == null) return null;
  final key = foldText(name);
  return children.where((c) => foldText(c.name) == key).firstOrNull?.id;
}

/// The household's school [name] names; null when none does.
String? schoolNamed(SchoolData data, String? name) {
  if (name == null) return null;
  final key = foldText(name);
  return data.schools.where((s) => foldText(s.name) == key).firstOrNull?.id;
}

/// What a sheet names that the wizard did not take (issue #388): the child of the
/// household the sheet names while the timetable is set up for another one, and the
/// school the sheet names while another existing school is chosen. Each is the sheet's own
/// word; null when the sheet agrees, names nobody of the household, or names nothing.
({String? child, String? school}) sheetDisagreement(
  TimetableSetupDraft draft,
  SchoolData data,
  List<({String id, String name})> children,
) {
  final import = draft.import;
  if (import == null) return (child: null, school: null);
  final member = import.member?.trim();
  final namedChild = childNamed(children, member);
  final school = import.school?.trim();
  final chosen = data.schools
      .where((s) => s.id == draft.schoolId)
      .firstOrNull
      ?.name;
  return (
    child: namedChild != null && namedChild != draft.childId ? member : null,
    school:
        school != null &&
            school.isNotEmpty &&
            chosen != null &&
            foldText(school) != foldText(chosen)
        ? school
        : null,
  );
}

/// The wizard. Null until [begin] ran with the household's data.
class TimetableSetupNotifier extends Notifier<SetupWizardState?> {
  /// The name a sheet's "X" gets ("Unterricht"), in the app's language.
  String _genericName = '';

  /// The school a sheet names, proposed as the new school's name.
  String? _sheetSchool;

  /// The household's children, for what a sheet names.
  List<({String id, String name})> _children = const [];

  @override
  SetupWizardState? build() => null;

  SetupWizardState get _s => state!;

  /// Starts the wizard for [args] in a household with [children] (id and name).
  void begin(
    SchoolData data,
    TimetableSetupArgs args, {
    required List<({String id, String name})> children,
    required String genericSubjectName,
  }) {
    _genericName = genericSubjectName;
    _children = children;
    final import = args.import;
    final askedChild =
        args.childId != null && children.any((c) => c.id == args.childId);
    final askedSchool =
        args.schoolId != null && data.schools.any((s) => s.id == args.schoolId);
    _sheetSchool = askedSchool ? null : import?.school;
    final childId = preselectChild(
      children: children,
      data: data,
      asked: args.childId,
      named: import?.member,
    );
    final schoolId = preselectSchool(
      data: data,
      asked: args.schoolId,
      childId: childId,
      named: import?.school,
    );
    var draft = TimetableSetupDraft.start(
      data,
      childId: childId,
      schoolId: schoolId,
      import: import,
      unplaced: args.unplaced,
    );
    // A household without a school starts on the new one; a sheet that names a school
    // the household does not have proposes that name.
    final newSchool = schoolId == null && data.schools.isEmpty;
    if (newSchool) draft = draft.withNewSchool(import?.school ?? '', data);
    state = SetupWizardState(
      draft: draft,
      place: _at(SetupStage.who),
      schoolChosen: schoolId != null || newSchool,
      childExplicit: askedChild,
      schoolExplicit: askedSchool,
      howChosen: import != null,
      importGiven: import != null,
      dirty: import != null,
    );
  }

  /// [draft] in place of the wizard's. What a failed write left (the school, the term,
  /// the subjects, the timetable) stays known; the slots are written again.
  void _edit(TimetableSetupDraft draft, {bool otherChild = false}) {
    final r = _s.resume;
    state = _s.copyWith(
      draft: draft,
      dirty: true,
      resume: SetupProgress(
        schoolId: r.schoolId,
        termId: r.termId,
        subjectIds: r.subjectIds,
        timetableId: otherChild ? null : r.timetableId,
      ),
    );
  }

  // ── step 1 ──────────────────────────────────────────────────────────────────────────

  void chooseChild(String childId, SchoolData data) {
    if (_s.draft.childId == childId) {
      state = _s.copyWith(childExplicit: true);
      return;
    }
    _edit(_s.draft.withChild(childId, data), otherChild: true);
    state = _s.copyWith(childExplicit: true);
  }

  void chooseSchool(String schoolId, SchoolData data) {
    if (_s.draft.schoolId == schoolId && _s.schoolChosen) {
      state = _s.copyWith(schoolExplicit: true);
      return;
    }
    state = _s.copyWith(
      draft: _s.draft.withSchool(schoolId, data),
      schoolChosen: true,
      schoolExplicit: true,
      dirty: true,
      resume: const SetupProgress(),
    );
  }

  /// The new school; answers its name so far (the one the sheet names, when it does).
  String chooseNewSchool(SchoolData data) {
    if (_s.newSchoolChosen) {
      state = _s.copyWith(schoolExplicit: true);
      return _s.draft.newSchoolName ?? '';
    }
    final name = _s.draft.newSchoolName ?? _sheetSchool ?? '';
    state = _s.copyWith(
      draft: _s.draft.withNewSchool(name, data),
      schoolChosen: true,
      schoolExplicit: true,
      dirty: true,
      resume: const SetupProgress(),
    );
    return name;
  }

  void nameNewSchool(String name, SchoolData data) {
    _edit(_s.draft.withNewSchool(name, data));
    state = _s.copyWith(schoolExplicit: true);
  }

  // ── step 2 ──────────────────────────────────────────────────────────────────────────

  /// By hand: an import read before is let go. Then on to the slots.
  void chooseByHand(SchoolData data) {
    final draft = _s.draft.isImport
        ? _s.draft.withImport(null, data)
        : _s.draft;
    if (!identical(draft, _s.draft)) _edit(draft);
    state = _s.copyWith(howChosen: true, way: SetupWay.hand, dirty: true);
    _go(_at(SetupStage.slotsIntro));
  }

  /// A sheet that was read: its slots and subjects replace what was there. Then on to
  /// the slots.
  ///
  /// A sheet that names a child of the household, or a school of it, decides who and
  /// where when nobody did: not asked for when the wizard opened, not chosen on step 1.
  /// Where someone did, the choice stays and the screens say what the sheet names
  /// ([sheetDisagreement]). A school the household does not have is proposed as the name
  /// of another school, again only while no school was chosen.
  void chooseImport(
    TimetableImport import,
    SchoolData data, {
    required SetupWay way,
    int unplaced = 0,
  }) {
    var draft = _s.draft;
    var schoolChosen = _s.schoolChosen;
    final child = childNamed(_children, import.member);
    if (child != null && !_s.childExplicit && child != draft.childId) {
      draft = draft.withChild(child, data);
    }
    if (!_s.schoolExplicit) {
      final school = schoolNamed(data, import.school);
      final named = import.school?.trim();
      if (school != null) {
        if (school != draft.schoolId || !schoolChosen) {
          draft = draft.withSchool(school, data);
          schoolChosen = true;
        }
      } else if (named != null && named.isNotEmpty) {
        _sheetSchool = named;
        if (draft.schoolId == null && schoolChosen) {
          draft = draft.withNewSchool(named, data);
        }
      }
    }
    _edit(draft.withImport(import, data, unplaced: unplaced));
    state = _s.copyWith(howChosen: true, way: way, schoolChosen: schoolChosen);
    _go(_at(SetupStage.slotsIntro));
  }

  // ── slots ───────────────────────────────────────────────────────────────────────────

  void setSlot(int position, SlotDraft slot) {
    if (position < 0 || position >= _s.draft.slots.length) return;
    if (_s.draft.slots[position] == slot) return;
    _edit(_s.draft.withSlotAt(position, slot));
  }

  /// A new lesson after the last slot, and its screen.
  void addSlot() {
    final slot = nextSlot(_s.draft.slots, SlotKind.lesson);
    _edit(_s.draft.withSlotAdded(slot));
    _go(_at(SetupStage.slot, slot: _s.draft.slots.length - 1));
  }

  /// Removes the slot at [position]; the screen moves on to the slot after it in the day,
  /// or to the overview when none is left after it.
  void removeSlot(int position) {
    final before = _s.draft.slots;
    if (position < 0 || position >= before.length) return;
    final order = slotOrder(before);
    final rank = order.indexOf(position);
    final draft = _s.draft.withoutSlotAt(position);
    int shift(int p) => p > position ? p - 1 : p;
    final history = [
      for (final h in _s.history)
        if (h.stage != SetupStage.slot)
          h
        else if (h.slot != position)
          _at(SetupStage.slot, slot: shift(h.slot)),
    ];
    final following = rank + 1 < order.length ? order[rank + 1] : null;
    _edit(draft);
    state = _s.copyWith(
      history: history,
      place: following == null
          ? _at(SetupStage.slotOverview)
          : _at(SetupStage.slot, slot: shift(following)),
    );
  }

  // ── subjects ────────────────────────────────────────────────────────────────────────

  void decide(String key, SubjectDecision decision) =>
      _edit(_s.draft.withDecision(key, decision));

  /// A sheet's "X" is proposed as general teaching ("Unterricht"), unless someone decided
  /// about it already or the scan took it for one of the household's subjects.
  void _nameGenericSubjects(SetupPlan plan) {
    var draft = _s.draft;
    for (final s in plan.resolved.newSubjects) {
      if (!s.isGeneric || s.suggestedId != null) continue;
      if (draft.decisions.containsKey(s.key)) continue;
      draft = draft.withDecision(s.key, SubjectDecision(name: _genericName));
    }
    if (!identical(draft, _s.draft)) state = _s.copyWith(draft: draft);
  }

  // ── moving ──────────────────────────────────────────────────────────────────────────

  void _go(SetupPlace place) {
    if (place == _s.place) return;
    state = _s.copyWith(
      place: place,
      history: [..._s.history, _s.place],
      failed: () => null,
    );
  }

  /// Opens [place] (an "edit" in the overview, a row of the slot overview).
  void goTo(SetupPlace place, SetupPlan plan) {
    if (place.stage == SetupStage.subject ||
        place.stage == SetupStage.overview) {
      _nameGenericSubjects(plan);
    }
    // A subject that is to be an existing one but is not chosen yet stops the way to the
    // overview.
    if (place.stage == SetupStage.overview) {
      final waiting = plan.resolved.newSubjects.indexWhere((x) => x.pending);
      if (waiting >= 0) place = _at(SetupStage.subject, subject: waiting);
    }
    _go(place);
  }

  /// The screen after this one. [plan] is what the screens show now.
  void next(SetupPlan plan) {
    final s = _s;
    final hasSubjects =
        s.draft.isImport && plan.resolved.newSubjects.isNotEmpty;
    SetupPlace? after;
    switch (s.stage) {
      case SetupStage.who:
        if (!s.whoComplete) return;
        after = _at(s.importGiven ? SetupStage.slotsIntro : SetupStage.how);
      case SetupStage.how:
        if (!s.howChosen) return;
        after = _at(SetupStage.slotsIntro);
      case SetupStage.slotsIntro:
        after = _at(SetupStage.slotOverview);
      case SetupStage.slot:
        final order = slotOrder(s.draft.slots);
        final rank = order.indexOf(s.slotAt);
        after = rank >= 0 && rank + 1 < order.length
            ? _at(SetupStage.slot, slot: order[rank + 1])
            : _at(SetupStage.slotOverview);
      case SetupStage.slotOverview:
        if (plan.slotIssues.isNotEmpty) return;
        after = hasSubjects
            ? _at(SetupStage.subject)
            : _at(SetupStage.overview);
      case SetupStage.subject:
        after = s.subjectAt + 1 < plan.resolved.newSubjects.length
            ? _at(SetupStage.subject, subject: s.subjectAt + 1)
            : _at(SetupStage.overview);
      case SetupStage.overview:
        return;
    }
    goTo(after, plan);
  }

  /// The first slot of the day, from the intro.
  void walkSlots() {
    final order = slotOrder(_s.draft.slots);
    _go(
      order.isEmpty
          ? _at(SetupStage.slotOverview)
          : _at(SetupStage.slot, slot: order.first),
    );
  }

  /// The screen before; false when this is the first, so leaving is next.
  bool back() {
    final s = _s;
    if (s.writing || s.history.isEmpty) return false;
    var previous = s.history.last;
    if (previous.stage == SetupStage.slot &&
        previous.slot >= s.draft.slots.length) {
      previous = _at(SetupStage.slotOverview);
    }
    state = s.copyWith(
      place: previous,
      history: s.history.sublist(0, s.history.length - 1),
      failed: () => null,
    );
    return true;
  }

  // ── writing ─────────────────────────────────────────────────────────────────────────

  /// Writes [request], continuing from what a failed write left ([SetupWizardState.resume]).
  Future<void> write(SetupWrite base) async {
    if (_s.writing) return;
    final request = SetupWrite(
      plan: base.plan,
      term: base.term,
      subjects: base.subjects,
      newSchool: base.newSchool,
      classLabel: base.classLabel,
      resume: _s.resume,
    );
    state = _s.copyWith(
      writing: true,
      failed: () => null,
      request: () => request,
    );
    final outcome = await ref
        .read(timetableSetupWriterProvider)
        .write(request, actor: ref.read(actingProfileProvider));
    if (state == null) return;
    state = switch (outcome) {
      SetupDone() => _s.copyWith(writing: false, done: () => outcome),
      SetupFailed() => _s.copyWith(
        writing: false,
        failed: () => outcome,
        resume: outcome.progress,
      ),
    };
  }

  /// The failed write again, from where it stopped.
  Future<void> retry() async {
    final request = _s.request;
    if (request == null || _s.failed == null) return;
    await write(request);
  }
}

final timetableSetupProvider =
    NotifierProvider.autoDispose<TimetableSetupNotifier, SetupWizardState?>(
      TimetableSetupNotifier.new,
    );
