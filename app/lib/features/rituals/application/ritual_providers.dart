import 'package:flutter/material.dart' show DateUtils;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/core/logging/log.dart';
import 'package:wuselwall/core/realtime/household_channel.dart';
import 'package:wuselwall/features/birthdays/application/birthday_list_providers.dart';
import 'package:wuselwall/features/birthdays/domain/birthday_dates.dart';
import 'package:wuselwall/features/board/application/board_providers.dart';
import 'package:wuselwall/features/calendar/application/calendar_providers.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/meals/application/meals_providers.dart';
import 'package:wuselwall/features/meals/domain/meal_models.dart';
import 'package:wuselwall/features/rituals/data/rituals_repository.dart';
import 'package:wuselwall/features/rituals/domain/countdown.dart';
import 'package:wuselwall/features/rituals/domain/ritual_models.dart';
import 'package:wuselwall/features/rituals/domain/table_question.dart';
import 'package:wuselwall/features/school/application/school_providers.dart';
import 'package:wuselwall/features/school/domain/school_models.dart';
import 'package:wuselwall/features/settings/application/household_settings_providers.dart';
import 'package:wuselwall/features/wusel/application/ambience.dart';
import 'package:wuselwall/features/wusel/application/wusel_settings.dart';

/// Whether the family has the rituals on (ADR-024). Off, the module's providers answer
/// their empty value without asking the server: no countdown, no wish, no question, no
/// look-back.
final ritualsOnProvider = Provider<bool>(
  (ref) => ref.watch(moduleOnProvider('rituals')),
);

/// The school holidays, read from the timetable's data while the school module is on
/// (ADR-024 `uses`); empty without a request while it is off. Holidays are core data
/// (regions), but today they reach the app only through the timetable's read.
final _holidaysProvider = Provider.autoDispose<List<HolidayRecord>>((ref) {
  if (!ref.watch(moduleOnProvider('school'))) return const <HolidayRecord>[];
  return ref.watch(schoolDataProvider).value?.holidays ??
      const <HolidayRecord>[];
});

/// Today's date, changing once a day rather than with every tick of the clock.
final ritualTodayProvider = Provider<DateTime>(
  (ref) => ref.watch(nowProvider.select(DateUtils.dateOnly)),
);

/// How far ahead Vorfreude looks (`rituals.countdown_days`, specs/27).
final countdownHorizonProvider = Provider.autoDispose<int>((ref) {
  final v = ref.watch(lighterDayProvider).value('rituals.countdown_days');
  return v is num ? v.toInt() : 7;
});

/// The longest window the `occurrences` function answers, both ends included
/// (`MAX_WINDOW_DAYS` in `supabase/functions/_shared/calendar_data.ts`).
const maxOccurrenceWindowDays = 62;

/// The window Vorfreude reads for a horizon of [days]: today to [days] ahead, and up
/// to 14 days back as far as the server's limit leaves room. The function returns
/// every occurrence overlapping the window, so travel that began before it still
/// counts down to the way home; the look back is only a margin. Calendar days, not
/// 24-hour durations: a clock change must not move the edge.
({DateTime from, DateTime to}) countdownWindow(DateTime today, int days) {
  final ahead = days.clamp(0, maxOccurrenceWindowDays - 1);
  final back = (maxOccurrenceWindowDays - 1 - ahead).clamp(0, 14);
  return (
    from: DateTime(today.year, today.month, today.day - back),
    to: DateTime(today.year, today.month, today.day + ahead),
  );
}

/// The occurrences of the next [countdownHorizonProvider] days: the source of the
/// marked events and the homecomings. A failed refetch keeps what was loaded before
/// and is logged, never shown on the wall.
final _horizonOccurrencesProvider = Provider.autoDispose<List<Occurrence>>((
  ref,
) {
  if (!ref.watch(ritualsOnProvider)) return const <Occurrence>[];
  final window = countdownWindow(
    ref.watch(ritualTodayProvider),
    ref.watch(countdownHorizonProvider),
  );
  final loaded = ref.watch(occurrencesProvider(window));
  if (loaded.hasError) {
    logError(
      'Vorfreude: the occurrences of the horizon did not load',
      error: loaded.error,
      stackTrace: loaded.stackTrace,
    );
  }
  return loaded.value?.occurrences ?? const <Occurrence>[];
});

/// Everything the family looks forward to, nearest first (specs/27 "Vorfreude"). While
/// the sources load it is what has loaded so far, never an error on the wall.
final countdownsProvider = Provider.autoDispose<List<Countdown>>((ref) {
  if (!ref.watch(ritualsOnProvider)) return const <Countdown>[];
  final day = ref.watch(lighterDayProvider);
  final members = ref.watch(membersProvider).value ?? const <Member>[];
  final holidays = ref.watch(_holidaysProvider);
  return countdowns(
    today: ref.watch(ritualTodayProvider),
    horizonDays: ref.watch(countdownHorizonProvider),
    members: members,
    occurrences: ref.watch(_horizonOccurrencesProvider),
    holidays: holidays,
    homecomings: day.value('rituals.countdown_return') != false,
    ferien: day.value('ambience.ferien') != false,
    birthdayList: ref.watch(birthdayEntriesProvider),
    birthdayListCounts: day.value('rituals.countdown_birthday_list') == true,
  );
});

/// The active members whose birthday is today, in board order. Birthdays are core: this
/// does not follow the rituals' switch.
final birthdaysTodayMembersProvider = Provider.autoDispose<List<Member>>((ref) {
  final today = ref.watch(ritualTodayProvider);
  final members = [
    for (final m in ref.watch(membersProvider).value ?? const <Member>[])
      if (m.active &&
          m.birthday != null &&
          nextBirthday(m.birthday!, today) == today)
        m,
  ]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  return members;
});

/// Today's first or last day of the school holidays, for the sky's ribbon. The sky is
/// core (ambience), so this does not follow the rituals' switch; it needs the holidays,
/// which come while the school module is on.
final ferienEdgeTodayProvider = Provider.autoDispose<FerienEdge?>(
  (ref) => ferienEdgeOn(
    ref.watch(_holidaysProvider),
    ref.watch(ritualTodayProvider),
  ),
);

/// The household's open and recently planned meal wishes; empty on a server without
/// them, so the wish cards stay away rather than showing an error.
final mealWishesProvider = FutureProvider.autoDispose<List<MealWish>>((
  ref,
) async {
  if (!ref.watch(ritualsOnProvider)) return const <MealWish>[];
  ref.watch(deviceKeyProvider);
  final householdId = ref.watch(deviceProvider).value?.householdId;
  if (householdId != null) {
    refreshOnInvalidation(ref, householdId: householdId, topic: 'meals');
  }
  final result = await ref.watch(ritualsRepositoryProvider).wishes();
  return result.valueOrNull ?? const <MealWish>[];
});

/// The family's own table questions and the bundled ones it hid.
final familyQuestionsProvider =
    FutureProvider.autoDispose<List<FamilyQuestion>>((ref) async {
      if (!ref.watch(ritualsOnProvider)) return const <FamilyQuestion>[];
      ref.watch(deviceKeyProvider);
      final householdId = ref.watch(deviceProvider).value?.householdId;
      if (householdId != null) {
        refreshOnInvalidation(ref, householdId: householdId, topic: 'meals');
      }
      final result = await ref.watch(ritualsRepositoryProvider).questions();
      return result.valueOrNull ?? const <FamilyQuestion>[];
    });

/// The look-back at the week starting on [weekStart] (a Monday); null on a server
/// without it.
final weekReviewProvider = FutureProvider.autoDispose
    .family<WeekReview?, DateTime>((ref, weekStart) async {
      if (!ref.watch(ritualsOnProvider)) return null;
      ref.watch(deviceKeyProvider);
      final result = await ref
          .watch(ritualsRepositoryProvider)
          .weekReview(weekStart);
      return result.valueOrNull;
    });

/// A bundled Tischfrage deck by language; empty for a language without one (Q53).
final bundledDeckProvider = FutureProvider.family<List<TableQuestion>, String>((
  ref,
  lang,
) async {
  if (!tableQuestionLanguages.contains(lang)) return const [];
  try {
    return parseDeck(
      await rootBundle.loadString('assets/table_questions/$lang.json'),
    );
  } on Object {
    return const [];
  }
});

/// Who the household's questions are for, from the children's birthdays (specs/27); null
/// until the members have loaded, so no question for the wrong age shows first.
final tableAgeGroupsProvider = Provider.autoDispose<List<TableAges>?>((ref) {
  final members = ref.watch(membersProvider).value;
  if (members == null) return null;
  final today = ref.watch(ritualTodayProvider);
  final children = members.where((m) => m.active && m.isChild);
  return tableAgeGroups([
    for (final c in children)
      if (c.birthday != null) ageOn(c.birthday!, today),
  ], hasChildren: children.isNotEmpty);
});

/// The household's questions for a device in [lang]: the bundled deck (for the children's
/// ages, below the age limit, minus what it hid) and its own questions, per age group.
/// Their order comes from [householdQuestion], per household and walk, so nothing here
/// depends on the clock.
final tableTracksProvider = Provider.autoDispose
    .family<List<TableTrack>, String>((ref, lang) {
      final limit = ref
          .watch(lighterDayProvider)
          .value('rituals.table_question_age_limit');
      return tableTracks(
        groups: ref.watch(tableAgeGroupsProvider) ?? const [],
        bundled:
            ref.watch(bundledDeckProvider(lang)).value ??
            const <TableQuestion>[],
        family:
            ref.watch(familyQuestionsProvider).value ??
            const <FamilyQuestion>[],
        ageLimit: limit is num ? limit.toInt() : null,
      );
    });

/// The Tischfrage of this moment for a device in [lang] (specs/27): null outside the
/// meal windows, when the household switched it off, or in a language without a deck.
/// Every device walks the same household order. Recomputed once a minute, not with
/// every tick of the clock.
final tableMomentProvider = Provider.autoDispose.family<TableMoment?, String>((
  ref,
  lang,
) {
  if (!ref.watch(ritualsOnProvider)) return null;
  final day = ref.watch(lighterDayProvider);
  final mode = day.value('rituals.table_question');
  if (mode == 'off' || !tableQuestionLanguages.contains(lang)) return null;
  final now = ref.watch(
    nowProvider.select(
      (n) => DateTime(n.year, n.month, n.day, n.hour, n.minute),
    ),
  );
  return tableMomentAt(
    now: now,
    mode: mode,
    lunch: day.value('rituals.table_question.lunch'),
    dinner: day.value('rituals.table_question.dinner'),
    warmIsDinner: (d) => ref.watch(warmSlotProvider(d)) == PlanSlot.dinner,
    bothWarm: (d) => ref.watch(warmSlotsProvider(d)).length == 2,
    tracks: ref.watch(tableTracksProvider(lang)),
    householdId: ref.watch(deviceProvider).value?.householdId ?? '',
  );
});

/// How many times this device pressed "Andere Frage" in a meal window, per age group's
/// question. Local on purpose: a shared "next" would be a write per tap (specs/27).
class TableSkipNotifier extends Notifier<Map<(int, int), int>> {
  @override
  Map<(int, int), int> build() => const {};

  void next(int window, int track) =>
      state = {...state, (window, track): (state[(window, track)] ?? 0) + 1};
}

final tableSkipProvider =
    NotifierProvider<TableSkipNotifier, Map<(int, int), int>>(
      TableSkipNotifier.new,
    );

/// The meal windows whose table question this device put away on Today (specs/27: "a
/// dismissible card"). Local and in memory: the next meal brings the card back.
class TableDismissNotifier extends Notifier<Set<int>> {
  @override
  Set<int> build() => const {};

  void dismiss(int window) => state = {...state, window};
}

final tableDismissProvider = NotifierProvider<TableDismissNotifier, Set<int>>(
  TableDismissNotifier.new,
);

/// The Monday of the week the look-back is about, while its window is open; null
/// otherwise (specs/27 "Wochenrückblick"). `rituals.week_review` sets when it opens
/// (default Sunday 16:00); it stays until 10:00 the next morning. Never rotates onto
/// the wall by itself.
final weekReviewDueProvider = Provider.autoDispose<DateTime?>((ref) {
  if (!ref.watch(ritualsOnProvider)) return null;
  final value = ref.watch(lighterDayProvider).value('rituals.week_review');
  if (value == null) {
    // Switched off (JSON null) or not yet loaded: the default only once loaded.
    final loaded = ref.watch(householdSettingsProvider).hasValue;
    if (loaded) return null;
  }
  final setting = value is Map
      ? value
      : const <String, Object?>{'weekday': 7, 'time': '16:00'};
  // A malformed value falls back to the default rather than breaking Today.
  final day = setting['weekday'];
  final weekday = day is num && day >= 1 && day <= 7 ? day.toInt() : 7;
  final time = minutesOfDay(setting['time']) ?? 16 * 60;
  final now = ref.watch(nowProvider);
  return weekReviewWeek(
    now,
    weekday: weekday,
    hour: time ~/ 60,
    minute: time % 60,
  );
});

/// The reviewed week's Monday when [now] falls between the opening on [weekday] at
/// [hour]:[minute] and 10:00 the next morning; else null. Opening at the weekend looks
/// back at that week; opening on a weekday looks back at the week before, so a look-back
/// on a Monday morning is not about the week that has only just begun.
DateTime? weekReviewWeek(
  DateTime now, {
  required int weekday,
  required int hour,
  required int minute,
}) {
  for (final back in const [0, 1]) {
    final day = DateTime(now.year, now.month, now.day - back);
    if (day.weekday != weekday) continue;
    final opens = DateTime(day.year, day.month, day.day, hour, minute);
    final closes = DateTime(day.year, day.month, day.day + 1, 10);
    if (!now.isBefore(opens) && now.isBefore(closes)) {
      final monday = DateTime(day.year, day.month, day.day - (day.weekday - 1));
      return day.weekday >= DateTime.saturday
          ? monday
          : DateTime(monday.year, monday.month, monday.day - 7);
    }
  }
  return null;
}
