import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/theme/ui_register.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/time/clock.dart';
import 'package:wuselwall/features/calendar/application/calendar_providers.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/rituals/application/ritual_providers.dart';
import 'package:wuselwall/features/rituals/application/today_tradition_provider.dart';
import 'package:wuselwall/features/rituals/application/tradition_meal_providers.dart';
import 'package:wuselwall/features/rituals/data/rituals_repository.dart';
import 'package:wuselwall/features/rituals/domain/ritual_models.dart';
import 'package:wuselwall/features/school/application/school_providers.dart';
import 'package:wuselwall/features/school/domain/school_models.dart';
import 'package:wuselwall/features/wusel/application/ambience.dart';
import 'package:wuselwall/features/wusel/application/wusel_settings.dart';

/// A family that switched the rituals off (ADR-024): the module's providers answer their
/// empty value and nothing asks the server. With the school module off, Vorfreude and the
/// sky's Ferien ribbon do without the holidays, without a request.

/// Counts every call; a call while the module is off is the failure this file looks for.
class _CountingRituals implements RitualsRepository {
  final calls = <String>[];

  @override
  Future<Result<List<MealWish>>> wishes() async {
    calls.add('wishes');
    return const Ok(<MealWish>[]);
  }

  @override
  Future<Result<List<FamilyQuestion>>> questions() async {
    calls.add('questions');
    return const Ok(<FamilyQuestion>[]);
  }

  @override
  Future<Result<WeekReview>> weekReview(DateTime weekStart) async {
    calls.add('weekReview');
    return Ok(WeekReview.fromJson({'week_start': '2026-11-23'}));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Monday 23 November 2026, a Sunday evening after it: the look-back would be due.
final _monday = DateTime(2026, 11, 23);
final _sundayEvening = DateTime(2026, 11, 29, 18);

/// The autumn holidays end today (the sky's "Morgen ist wieder Schule"); the Christmas
/// holidays start within Vorfreude's week.
final _holidays = [
  HolidayRecord(
    id: 'h1',
    name: 'Herbstferien',
    startsOn: DateTime(2026, 11, 16),
    endsOn: DateTime(2026, 11, 29),
  ),
  HolidayRecord(
    id: 'h2',
    name: 'Weihnachtsferien',
    startsOn: DateTime(2026, 12, 5),
    endsOn: DateTime(2027, 1, 3),
  ),
];

ProviderContainer _container({
  required Map<String, bool> switches,
  required _CountingRituals rituals,
  required List<String> asked,
}) {
  final container = ProviderContainer(
    overrides: [
      moduleSwitchesProvider.overrideWithValue(switches),
      ritualsRepositoryProvider.overrideWithValue(rituals),
      nowProvider.overrideWithValue(_sundayEvening),
      lighterDayProvider.overrideWithValue(
        resolveLighterDay(
          entries: const [],
          register: UiRegister.kiosk,
          deviceId: null,
          acting: null,
        ),
      ),
      membersProvider.overrideWith((ref) async => const <Member>[]),
      schoolDataProvider.overrideWith((ref) async {
        asked.add('school');
        return SchoolData(
          schools: const [],
          periods: const [],
          terms: const [],
          subjects: const [],
          timetables: const [],
          lessons: const [],
          exceptions: const [],
          holidays: _holidays,
        );
      }),
      occurrencesProvider.overrideWith((ref, window) async {
        asked.add('occurrences');
        return const OccurrenceWindow(
          timezone: 'Europe/Zurich',
          occurrences: [],
        );
      }),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('with the rituals off nothing of them is fetched or shown', () async {
    final rituals = _CountingRituals();
    final asked = <String>[];
    final c = _container(
      switches: const {'rituals': false},
      rituals: rituals,
      asked: asked,
    );

    expect(c.read(ritualsOnProvider), isFalse);
    expect(await c.read(mealWishesProvider.future), isEmpty);
    expect(await c.read(familyQuestionsProvider.future), isEmpty);
    expect(await c.read(weekReviewProvider(_monday).future), isNull);
    final countdowns = c.listen(countdownsProvider, (_, _) {});
    final tradition = c.listen(todayTraditionProvider, (_, _) {});
    final meals = c.listen(
      traditionMealSuggestionsProvider(_monday),
      (_, _) {},
    );
    await pumpEventQueue();
    expect(countdowns.read(), isEmpty);
    expect(tradition.read(), isNull);
    expect(meals.read(), isEmpty);
    expect(c.read(tableMomentProvider('de')), isNull);
    expect(c.read(weekReviewDueProvider), isNull);

    expect(rituals.calls, isEmpty, reason: 'no call to the rituals');
    expect(asked, isEmpty, reason: 'no occurrences and no school data');
  });

  test('switched on, the same providers ask the server', () async {
    final rituals = _CountingRituals();
    final asked = <String>[];
    final c = _container(switches: const {}, rituals: rituals, asked: asked);

    expect(c.read(ritualsOnProvider), isTrue);
    await c.read(mealWishesProvider.future);
    await c.read(familyQuestionsProvider.future);
    await c.read(weekReviewProvider(_monday).future);
    expect(c.read(weekReviewDueProvider), _monday);
    final countdowns = c.listen(countdownsProvider, (_, _) {});
    await pumpEventQueue();
    expect(rituals.calls, ['wishes', 'questions', 'weekReview']);
    expect(asked, containsAll(['occurrences', 'school']));
    expect(countdowns.read().map((c) => c.title), ['Weihnachtsferien']);
  });

  test(
    'with the school module off there are no Ferien and no request',
    () async {
      final rituals = _CountingRituals();
      final asked = <String>[];
      final c = _container(
        switches: const {'school': false},
        rituals: rituals,
        asked: asked,
      );

      final countdowns = c.listen(countdownsProvider, (_, _) {});
      final edge = c.listen(ferienEdgeTodayProvider, (_, _) {});
      await pumpEventQueue();
      expect(countdowns.read(), isEmpty);
      expect(edge.read(), isNull);
      expect(asked, isNot(contains('school')));
    },
  );

  test(
    'the sky\'s Ferien ribbon is not the rituals\': it stays when they are off',
    () async {
      final asked = <String>[];
      final c = _container(
        switches: const {'rituals': false},
        rituals: _CountingRituals(),
        asked: asked,
      );

      final edge = c.listen(ferienEdgeTodayProvider, (_, _) {});
      await pumpEventQueue();
      expect(edge.read(), isNotNull);
      expect(asked, ['school']);
    },
  );
}
