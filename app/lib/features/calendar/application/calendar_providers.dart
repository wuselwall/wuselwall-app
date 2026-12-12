import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/realtime/household_channel.dart';
import 'package:wuselwall/core/server/server_providers.dart';
import 'package:wuselwall/core/text/suggest.dart';
import 'package:wuselwall/features/calendar/data/calendar_repository.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/calendar/domain/usual_week.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/wusel/application/wusel_settings.dart';

/// How many days the calendar shows at once. The week starts on Monday (specs/05).
enum CalendarMode {
  day(1),
  threeDays(3),
  week(7),

  /// Today and the next three days: a child's whole calendar (specs/09 "What a child
  /// sees"). Never offered in the toolbar; a child has no other mode.
  nextDays(4),

  /// The read-only month overview: six weeks from the Monday on or before the first
  /// of the month, so every month fits the same grid.
  month(42);

  const CalendarMode(this.days);

  /// Days on screen; for the shorter modes also the step of previous/next (the month
  /// steps by a month).
  final int days;
}

/// What the calendar shows: a mode and the date it is anchored on (local midnight).
class CalendarView {
  const CalendarView({required this.mode, required this.anchor});

  final CalendarMode mode;
  final DateTime anchor;

  /// The first and last column (inclusive local dates).
  DateTime get from => switch (mode) {
    CalendarMode.week => _mondayOf(anchor),
    CalendarMode.month => _mondayOf(month),
    _ => anchor,
  };

  /// The month in view (its first day), for the month mode's title and grid.
  DateTime get month => DateTime(anchor.year, anchor.month);

  DateTime get to => _addCalendarDays(from, mode.days - 1);

  /// The day columns, from [from] on.
  List<DateTime> get days => [
    for (var i = 0; i < mode.days; i++) _addCalendarDays(from, i),
  ];

  /// The day a new event starts on (local midnight): [today] while it is in view,
  /// otherwise the first day shown.
  /// In the month mode: today while it is in that month, otherwise its first day.
  DateTime newEventDay(DateTime today) {
    final day = DateTime(today.year, today.month, today.day);
    if (mode == CalendarMode.month) {
      return day.year == anchor.year && day.month == anchor.month ? day : month;
    }
    return days.contains(day) ? day : from;
  }

  /// Moves by calendar days, preserving the local midnight across DST changes; the
  /// month mode moves to the first of the previous or next month.
  CalendarView shifted(int direction) => CalendarView(
    mode: mode,
    anchor: mode == CalendarMode.month
        ? DateTime(anchor.year, anchor.month + direction)
        : _addCalendarDays(anchor, direction * mode.days),
  );
}

DateTime _addCalendarDays(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

DateTime _mondayOf(DateTime date) =>
    _addCalendarDays(date, DateTime.monday - date.weekday);

/// How long the calendar may be out of use before it shows today again (FR-1.25).
const calendarRestsAfter = Duration(minutes: 30);

/// The calendar's mode and anchor. Previous and next move by the mode's span; in week
/// mode they move by a week, always keeping the Monday of the week in view, and in the
/// month mode by a month.
///
/// The day in view is kept only while the calendar is in use: after
/// [calendarRestsAfter] without a look or a touch it shows today again, in the same
/// mode (specs/05 "Back to today").
class CalendarViewNotifier extends Notifier<CalendarView> {
  bool _modeWasSelected = false;
  DateTime? _usedAt;

  @override
  CalendarView build() {
    final now = DateTime.now();
    return CalendarView(
      // CalendarPage chooses the responsive default once it knows the viewport.
      mode: CalendarMode.day,
      anchor: DateTime(now.year, now.month, now.day),
    );
  }

  /// Applies a phone/tablet default while the person has not chosen a view.
  /// Explicit selections survive tab changes and viewport rotations.
  void setResponsiveMode(CalendarMode mode) {
    if (_modeWasSelected || state.mode == mode) return;
    state = CalendarView(mode: mode, anchor: state.anchor);
  }

  void setMode(CalendarMode mode) {
    used();
    _modeWasSelected = true;
    state = CalendarView(mode: mode, anchor: state.anchor);
  }

  /// Opens [day] in the day view: a tap on a day of the month, where editing happens.
  void openDay(DateTime day) {
    used();
    _modeWasSelected = true;
    state = CalendarView(
      mode: CalendarMode.day,
      anchor: DateTime(day.year, day.month, day.day),
    );
  }

  void previous() => _shift(-1);

  void next() => _shift(1);

  void today() {
    used();
    final now = DateTime.now();
    state = CalendarView(
      mode: state.mode,
      anchor: DateTime(now.year, now.month, now.day),
    );
  }

  /// Someone touched the calendar or chose where it looks.
  void used([DateTime? now]) => _usedAt = now ?? DateTime.now();

  /// The calendar comes on screen (its tab is opened, the app returns from the
  /// background): after more than [calendarRestsAfter] out of use it shows today.
  void shown([DateTime? now]) {
    now ??= DateTime.now();
    final usedAt = _usedAt;
    _usedAt = now;
    if (usedAt != null && now.difference(usedAt) > calendarRestsAfter) {
      _toToday(now);
    }
  }

  /// The calendar stayed on screen untouched for [calendarRestsAfter].
  void rested([DateTime? now]) {
    now ??= DateTime.now();
    _usedAt = now;
    _toToday(now);
  }

  void _toToday(DateTime now) {
    final day = DateTime(now.year, now.month, now.day);
    if (state.anchor == day) return;
    state = CalendarView(mode: state.mode, anchor: day);
  }

  void _shift(int direction) {
    used();
    state = state.shifted(direction);
  }
}

/// Not auto-disposed: the mode and the week in view survive a trip to the shopping tab.
final calendarViewProvider =
    NotifierProvider<CalendarViewNotifier, CalendarView>(
      CalendarViewNotifier.new,
    );

/// Occurrences from [from] to [to] (inclusive local dates). Refetched when another
/// device changes the calendar (the `calendar` topic).
final occurrencesProvider = FutureProvider.autoDispose
    .family<OccurrenceWindow, ({DateTime from, DateTime to})>((
      ref,
      window,
    ) async {
      ref.watch(deviceKeyProvider);
      final householdId = ref.watch(
        deviceProvider.select((d) => d.value?.householdId),
      );
      if (householdId != null) {
        refreshOnInvalidation(
          ref,
          householdId: householdId,
          topic: 'calendar',
          also: {'board', 'settings', 'school'},
        );
      }
      return (await ref
              .watch(calendarRepositoryProvider)
              .occurrences(window.from, window.to))
          .unwrap();
    });

/// The month view's occurrences from [from] to [to] with the window's public holidays
/// (`holidays` of the `occurrences` function). Refetched like [occurrencesProvider].
final monthOccurrencesProvider = FutureProvider.autoDispose
    .family<OccurrenceWindow, ({DateTime from, DateTime to})>((
      ref,
      window,
    ) async {
      ref.watch(deviceKeyProvider);
      final householdId = ref.watch(
        deviceProvider.select((d) => d.value?.householdId),
      );
      if (householdId != null) {
        refreshOnInvalidation(
          ref,
          householdId: householdId,
          topic: 'calendar',
          also: {'board', 'settings', 'school'},
        );
      }
      return (await ref
              .watch(calendarRepositoryProvider)
              .occurrences(window.from, window.to, holidays: true))
          .unwrap();
    });

/// Whether appointments can be searched here: the server has the `search` function
/// (FR-10.2). The search offers nothing about the calendar where it has not.
final eventSearchSupportedProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(serverSupportsProvider(featureSearch)),
);

/// The appointments that answer a query, asked of the server once per query.
///
/// One try: a provider's usual retries (ten, backing off over half a minute) would keep
/// the progress line up all that time before the search says that the server did not
/// answer. The failure row has its own "try again".
final eventSearchProvider = FutureProvider.autoDispose
    .family<EventSearchResult, String>((ref, query) async {
      ref.watch(deviceKeyProvider);
      return (await ref.watch(calendarRepositoryProvider).search(query))
          .unwrap();
    }, retry: (_, _) => null);

/// One event for the editor, loaded when an existing appointment is opened.
final calendarEventProvider = FutureProvider.autoDispose
    .family<CalendarEvent, String>((ref, id) async {
      ref.watch(deviceKeyProvider);
      return (await ref.watch(calendarRepositoryProvider).event(id)).unwrap();
    });

/// The raw history behind the editor's proposals: `api.events` (the last 500
/// appointments by change date). The editor treats a failure as "nothing to propose".
final _eventHistoryRowsProvider =
    FutureProvider.autoDispose<List<EventHistoryRow>>((ref) async {
      ref.watch(deviceKeyProvider);
      final withIcon = ref.watch(lighterDaySupportedProvider);
      return (await ref
              .watch(calendarRepositoryProvider)
              .titleHistory(withIcon: withIcon))
          .unwrap();
    });

/// Earlier appointment titles with their usual place and picture, grouped in the app.
final eventTitleHistoryProvider =
    FutureProvider.autoDispose<List<TextSuggestion>>((ref) async {
      final rows = await ref.watch(_eventHistoryRowsProvider.future);
      return buildSuggestions([
        for (final r in rows)
          SuggestionRow(
            text: r.title,
            usedAt: r.updatedAt,
            location: r.location,
            iconKey: r.iconKey,
          ),
      ]);
    });

/// The places of those appointments: each distinct non-empty one, counted.
final eventPlaceHistoryProvider =
    FutureProvider.autoDispose<List<TextSuggestion>>((ref) async {
      final rows = await ref.watch(_eventHistoryRowsProvider.future);
      return buildSuggestions([
        for (final r in rows)
          if ((r.location ?? '').trim().isNotEmpty)
            SuggestionRow(text: r.location!, usedAt: r.updatedAt),
      ]);
    });

/// Every member's usual week (`api.usual_weeks`), for the settings page, which
/// refreshes it after a save.
final usualWeeksProvider = FutureProvider.autoDispose<List<UsualWeek>>((
  ref,
) async {
  ref.watch(deviceKeyProvider);
  final household = ref.watch(
    deviceProvider.select((d) => d.value?.householdId),
  );
  if (household != null) {
    refreshOnInvalidation(ref, householdId: household, topic: 'calendar');
  }
  return (await ref.watch(calendarRepositoryProvider).usualWeeks()).unwrap();
});

/// Whether the server keeps a reminder of its own with an event (specs/05 "A reminder
/// for one event"). Without it the editor does not offer the choice: an older server
/// would drop it without a word.
final eventReminderSupportedProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(serverSupportsProvider(featureEventReminder)),
);
