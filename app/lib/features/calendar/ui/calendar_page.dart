import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/async_value_view.dart';
import 'package:wuselwall/core/ui/swipe_stepper.dart';
import 'package:wuselwall/features/birthdays/application/birthday_list_providers.dart';
import 'package:wuselwall/features/birthdays/application/birthday_providers.dart';
import 'package:wuselwall/features/birthdays/domain/birthday_entry.dart';
import 'package:wuselwall/features/board/application/board_providers.dart';
import 'package:wuselwall/features/board/ui/board_format.dart';
import 'package:wuselwall/features/calendar/application/calendar_providers.dart';
import 'package:wuselwall/features/calendar/ui/calendar_board.dart';
import 'package:wuselwall/features/calendar/ui/calendar_layout.dart';
import 'package:wuselwall/features/calendar/ui/calendar_month.dart';
import 'package:wuselwall/features/calendar/ui/calendar_section.dart';
import 'package:wuselwall/features/calendar/ui/event_edit_args.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/kid/application/child_view.dart';

/// The calendar tab's body: the grid for the chosen mode. The home page owns the app
/// bar (its toolbar is [CalendarToolbar]), so this has no Scaffold of its own.
class CalendarPage extends ConsumerStatefulWidget {
  const CalendarPage({super.key});

  @override
  ConsumerState<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends ConsumerState<CalendarPage>
    with WidgetsBindingObserver {
  bool? _lastCompact;
  late final CalendarViewNotifier _nav;
  Timer? _rest;

  @override
  void initState() {
    super.initState();
    _nav = ref.read(calendarViewProvider.notifier);
    WidgetsBinding.instance.addObserver(this);
    // Back on screen: after half an hour away the calendar shows today (FR-1.25).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _nav.shown();
    });
    _armRest();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _rest?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    _nav.shown();
    _armRest();
  }

  /// On screen and untouched for half an hour, the calendar goes back to today too.
  /// A page above it (the editor) is somebody at work: the day stays.
  void _armRest() {
    _rest?.cancel();
    _rest = Timer(calendarRestsAfter, () {
      if (!mounted) return;
      if (ModalRoute.of(context)?.isCurrent ?? true) _nav.rested();
      _armRest();
    });
  }

  void _touched() {
    _nav.used();
    _armRest();
  }

  @override
  Widget build(BuildContext context) {
    // Every step in the toolbar counts as use, like a touch on the page.
    ref.listen(calendarViewProvider, (_, _) => _armRest());
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _touched(),
      onPointerSignal: (_) => _touched(),
      child: _page(context),
    );
  }

  Widget _page(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 600;
    if (_lastCompact != compact) {
      _lastCompact = compact;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref
            .read(calendarViewProvider.notifier)
            .setResponsiveMode(compact ? CalendarMode.day : CalendarMode.week);
      });
    }

    final view = ref.watch(calendarViewProvider);
    final nav = ref.read(calendarViewProvider.notifier);
    // The buttons' height stays free at the grids' end (the FAB stack of
    // calendar_section.dart).
    final clearance = calendarFabClearance(
      smallButtons: CalendarFab.moduleActions(context, ref).isNotEmpty,
    );
    // A child has one calendar: their own appointments, today and the next three
    // days, with no way to another day or to anyone else's (specs/09).
    final child = ref.watch(childCalendarProvider);
    if (child != null) {
      return _grid(
        CalendarView(mode: CalendarMode.nextDays, anchor: child.from),
        clearance,
        onlyOf: child.id,
      );
    }
    // A swipe is the toolbar's previous and next (specs/09 "Gestures").
    return SwipeStepper(
      onPrevious: nav.previous,
      onNext: nav.next,
      child: view.mode == CalendarMode.month
          ? CalendarMonthView(view: view, bottomClearance: clearance)
          : _grid(view, clearance),
    );
  }

  Widget _grid(CalendarView view, double clearance, {String? onlyOf}) {
    final window = (from: view.from, to: view.to);
    final occurrences = ref.watch(occurrencesProvider(window));
    final members = ref.watch(membersProvider).value ?? const <Member>[];
    // Minute resolution: the now line moves, the grid does not rebuild every second.
    final now = ref.watch(nowProvider.select(_toMinute));
    // Birthdays are information here, as in the month: shown whatever the birthday
    // ambience says. A child's own days carry none.
    final listed = ref.watch(birthdayEntriesProvider);
    final birthdays = onlyOf != null
        ? const <List<DayBirthday>>[]
        : [for (final day in view.days) dayBirthdays(day, members, listed)];
    // The last window stays, dimmed, while the next one loads.
    return AsyncValueView(
      value: occurrences,
      keepPrevious: true,
      onRetry: () => ref.invalidate(occurrencesProvider(window)),
      data: (data) => CalendarBoard(
        view: view,
        window: onlyOf == null ? data : occurrencesOfChild(data, onlyOf),
        members: members,
        now: now,
        bottomClearance: clearance,
        birthdays: birthdays,
        onNewEvent: (day, startMinute) => unawaited(
          context.push(
            Routes.eventNew,
            extra: EventEditArgs(
              date: day,
              startMinute: startMinute,
              allDay: startMinute == null,
            ),
          ),
        ),
      ),
    );
  }
}

DateTime _toMinute(DateTime t) =>
    DateTime(t.year, t.month, t.day, t.hour, t.minute);

/// The view menu's entry that opens the search instead of choosing a view.
const _searchEntry = 'search';

/// One row of calendar controls. Narrow screens use a menu for the view selector.
class CalendarToolbar extends ConsumerWidget {
  const CalendarToolbar({this.compact = false, super.key});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    // A child's calendar has nothing to choose: the bar only says what it shows.
    if (ref.watch(childCalendarProvider) != null) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          l10n.calendarChildDays,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleSmall,
        ),
      );
    }
    final view = ref.watch(calendarViewProvider);
    final nav = ref.read(calendarViewProvider.notifier);
    // The calendar's way into the search (FR-10.2): for appointments where the server
    // can search them, else the search over everything else.
    final searchable = ref.watch(eventSearchSupportedProvider);
    final searchLabel = searchable ? l10n.searchEventsTitle : l10n.searchTitle;
    void openSearch() =>
        unawaited(context.push(Routes.searchPath(events: searchable)));
    // The day view's heading under the bar names the day in full, so the bar keeps
    // it short ("Mo 26.10.") and never cuts it; the tooltip has it whole.
    final label = switch (view.mode) {
      CalendarMode.day =>
        '${context.weekdayShort(view.from)} ${context.dayMonth(view.from)}',
      CalendarMode.month => context.monthYear(view.month),
      _ => l10n.calendarRange(
        context.dayMonth(view.from),
        context.dayMonth(view.to),
      ),
    };
    final modes = <CalendarMode, String>{
      CalendarMode.day: l10n.calendarDay,
      CalendarMode.threeDays: l10n.calendarThreeDays,
      CalendarMode.week: l10n.calendarWeek,
      CalendarMode.month: l10n.calendarMonth,
    };
    final previous = IconButton(
      tooltip: l10n.calendarPrevious,
      icon: const Icon(Icons.chevron_left),
      onPressed: nav.previous,
    );
    final next = IconButton(
      tooltip: l10n.calendarNext,
      icon: const Icon(Icons.chevron_right),
      onPressed: nav.next,
    );
    // The narrow bar abbreviates the month ("Okt. 2026"); the tooltip has it whole.
    Widget range(TextAlign align, {bool short = false}) => Tooltip(
      message: view.mode == CalendarMode.day
          ? context.fullDate(view.from)
          : label,
      child: Text(
        short && view.mode == CalendarMode.month
            ? context.monthYearShort(view.month)
            : label,
        textAlign: align,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.titleSmall,
      ),
    );
    Widget narrow() => Row(
      children: [
        previous,
        Expanded(child: range(TextAlign.center, short: true)),
        next,
        IconButton(
          tooltip: l10n.calendarToday,
          icon: const Icon(Icons.today_outlined),
          onPressed: nav.today,
        ),
        // The menu's values are the views, and [_searchEntry] for the search: this bar
        // has no room for a search button of its own (it would push the date out), so
        // the entry is here, under the views (FR-10.2).
        PopupMenuButton<Object>(
          tooltip: l10n.calendarChooseView,
          initialValue: view.mode,
          icon: Icon(switch (view.mode) {
            CalendarMode.day => Icons.view_day_outlined,
            CalendarMode.threeDays ||
            CalendarMode.nextDays => Icons.view_column_outlined,
            CalendarMode.week => Icons.view_week_outlined,
            CalendarMode.month => Icons.calendar_view_month_outlined,
          }),
          onSelected: (choice) => switch (choice) {
            final CalendarMode mode => nav.setMode(mode),
            _ => openSearch(),
          },
          itemBuilder: (_) => [
            for (final mode in modes.entries)
              CheckedPopupMenuItem<CalendarMode>(
                value: mode.key,
                checked: view.mode == mode.key,
                child: Text(mode.value),
              ),
            const PopupMenuDivider(),
            PopupMenuItem<Object>(
              key: const ValueKey('calendar-search'),
              value: _searchEntry,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.search),
                title: Text(searchLabel),
              ),
            ),
          ],
        ),
      ],
    );
    // Wide: the navigation stays together after the title, the view on the right.
    // "Heute" is a word where there is room for it, else the icon of the narrow bar.
    Widget wide({required bool todayWord}) => Row(
      children: [
        if (todayWord)
          TextButton(onPressed: nav.today, child: Text(l10n.calendarToday))
        else
          IconButton(
            tooltip: l10n.calendarToday,
            icon: const Icon(Icons.today_outlined),
            onPressed: nav.today,
          ),
        previous,
        next,
        const SizedBox(width: 8),
        Expanded(child: range(TextAlign.start)),
        const SizedBox(width: 12),
        SegmentedButton<CalendarMode>(
          showSelectedIcon: false,
          segments: [
            for (final mode in modes.entries)
              ButtonSegment(value: mode.key, label: Text(mode.value)),
          ],
          selected: {view.mode},
          onSelectionChanged: (modes) => nav.setMode(modes.first),
        ),
        IconButton(
          key: const ValueKey('calendar-search'),
          tooltip: searchLabel,
          icon: const Icon(Icons.search),
          onPressed: openSearch,
        ),
      ],
    );
    if (!compact) {
      // The French and Spanish labels are longer: the four view buttons take up to
      // 520 px, so a bar with less room than that, the navigation and the search button
      // takes the narrow one, and only a wide one has room for the word beside them.
      return LayoutBuilder(
        builder: (context, box) {
          final room = box.maxWidth / MediaQuery.textScalerOf(context).scale(1);
          if (room < 808) return narrow();
          return wide(todayWord: room >= 900);
        },
      );
    }
    return narrow();
  }
}
