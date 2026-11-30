import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/server/server_providers.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/school/application/school_providers.dart';
import 'package:wuselwall/features/school/data/proposals_repository.dart';
import 'package:wuselwall/features/school/data/school_repository.dart';
import 'package:wuselwall/features/school/domain/proposal_models.dart';
import 'package:wuselwall/features/school/domain/school_models.dart';
import 'package:wuselwall/features/school/ui/pack_item_sheet.dart';

import '../support/fake_school.dart';
import '../support/fakes.dart';

// The Stundenplan switched off by the family (ADR-024, issue #349): the module's own
// providers answer nothing and ask the server nothing of the module, so the calendar, the
// wall, the kid pages and the packing reminder that still read them show no school.
// Test data only.

const _guardian = Member(
  id: 'm-guardian',
  displayName: 'Parent',
  color: Color(0xFF2E7D6B),
  role: Role.guardian,
  active: true,
);
const _child = Member(
  id: kidId,
  displayName: 'Child',
  color: Color(0xFFFF8800),
  role: Role.member,
  active: true,
  isChild: true,
);

final _holiday = HolidayRecord.fromJson({
  'id': 'h-1',
  'school_id': null,
  'name': 'Herbstferien',
  'starts_on': '2026-10-19',
  'ends_on': '2026-10-30',
  'kind': 'holiday',
  'source': 'manual',
});

/// Counts what the providers ask the server for.
class _CountingSchool extends FakeSchoolRepository {
  _CountingSchool() : super(data: referenceSchoolData(holidays: [_holiday]));

  int allCalls = 0;
  int weekCalls = 0;
  int holidayCalls = 0;

  @override
  Future<Result<SchoolData>> all() {
    allCalls++;
    return super.all();
  }

  @override
  Future<Result<SchoolWeek>> week({
    required DateTime from,
    required DateTime to,
  }) {
    weekCalls++;
    return super.week(from: from, to: to);
  }

  @override
  Future<Result<List<HolidayRecord>>> holidays() async {
    holidayCalls++;
    return Ok(data.holidays);
  }
}

class _CountingProposals extends FakeProposalsRepository {
  _CountingProposals() : super(open: [proposalFrom(_payload)]);

  int calls = 0;

  @override
  Future<Result<List<ProposalRecord>>> open() {
    calls++;
    return super.open();
  }
}

const _payload =
    '{"format": "wuselwall-timetable/1", "member": "Child", '
    '"lessons": [{"day": "Mo", "period": 1, "subject": "Ma"}]}';

class _Acting extends ActingProfileNotifier {
  _Acting(this.id);

  final String id;

  @override
  String? build() => id;
}

({ProviderContainer c, _CountingSchool school, _CountingProposals proposals})
_container({required bool schoolOn}) {
  final school = _CountingSchool();
  final proposals = _CountingProposals();
  final c = ProviderContainer(
    overrides: [
      // No device: nothing subscribes to the household channel in this test.
      deviceProvider.overrideWithValue(const AsyncData(null)),
      membersProvider.overrideWith((ref) async => [_guardian, _child]),
      actingProfileProvider.overrideWith(() => _Acting(_guardian.id)),
      packItemsSupportedProvider.overrideWithValue(true),
      moduleSwitchesProvider.overrideWithValue({'school': schoolOn}),
      schoolRepositoryProvider.overrideWithValue(school),
      proposalsRepositoryProvider.overrideWithValue(proposals),
    ],
  );
  addTearDown(c.dispose);
  c.listen(membersProvider, (_, _) {});
  return (c: c, school: school, proposals: proposals);
}

void main() {
  final week = (DateTime(2026, 10, 12), DateTime(2026, 10, 18));

  group('the Stundenplan on', () {
    test('the providers read the school as before', () async {
      final t = _container(schoolOn: true);
      await t.c.read(membersProvider.future);
      expect(t.c.read(schoolOnProvider), isTrue);

      final data = await t.c.read(schoolDataProvider.future);
      expect(data.timetables, isNotEmpty);
      expect(t.school.allCalls, 1);

      final days = await t.c.read(schoolWeekProvider(week).future);
      expect(days.days, isNotEmpty);
      expect(t.school.weekCalls, 1);

      expect(await t.c.read(openProposalsProvider.future), hasLength(1));
      expect(t.proposals.calls, 1);
      expect(t.c.read(canNotePackItemProvider), isTrue);
    });
  });

  group('the Stundenplan off', () {
    test('no school data, only the holidays, which are core', () async {
      final t = _container(schoolOn: false);
      expect(t.c.read(schoolOnProvider), isFalse);

      final data = await t.c.read(schoolDataProvider.future);
      expect(data.schools, isEmpty);
      expect(data.periods, isEmpty);
      expect(data.terms, isEmpty);
      expect(data.subjects, isEmpty);
      expect(data.timetables, isEmpty);
      expect(data.lessons, isEmpty);
      expect(data.exceptions, isEmpty);
      expect(data.hasSchool, isFalse);
      expect(data.holidays.map((h) => h.id), ['h-1']);
      expect(t.school.allCalls, 0, reason: 'the module\'s views are not read');
      expect(t.school.holidayCalls, 1);
    });

    test('no school week, no things to bring, no server call', () async {
      final t = _container(schoolOn: false);
      final days = await t.c.read(schoolWeekProvider(week).future);
      expect(days.days, isEmpty);
      expect(days.timetables, isEmpty);
      expect(days.pack, isEmpty);
      expect(days.toBringOf(kidId, DateTime(2026, 10, 13)), isEmpty);
      expect(t.school.weekCalls, 0);
    });

    test('no proposals and nothing to note', () async {
      final t = _container(schoolOn: false);
      await t.c.read(membersProvider.future);
      expect(await t.c.read(openProposalsProvider.future), isEmpty);
      expect(t.proposals.calls, 0);
      expect(t.c.read(canNotePackItemProvider), isFalse);
    });

    test('a server without switches counts the module as on', () async {
      final school = _CountingSchool();
      final c = ProviderContainer(
        overrides: [
          deviceProvider.overrideWithValue(const AsyncData(null)),
          moduleSwitchesProvider.overrideWithValue(const {}),
          schoolRepositoryProvider.overrideWithValue(school),
        ],
      );
      addTearDown(c.dispose);
      expect(c.read(schoolOnProvider), isTrue);
      await c.read(schoolDataProvider.future);
      expect(school.allCalls, 1);
    });
  });
}
