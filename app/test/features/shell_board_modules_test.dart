import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/app.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/theme/app_theme.dart';
import 'package:wuselwall/app/theme/night.dart';
import 'package:wuselwall/app/theme/palette.dart';
import 'package:wuselwall/app/theme/ui_register.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/board/application/board_providers.dart';
import 'package:wuselwall/features/board/application/board_slots.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/board/ui/board_footer.dart';
import 'package:wuselwall/features/board/ui/board_header.dart';
import 'package:wuselwall/features/board/ui/board_next_up.dart';
import 'package:wuselwall/features/board/ui/board_presence.dart';
import 'package:wuselwall/features/board/ui/board_zones.dart';
import 'package:wuselwall/features/board/ui/details/member_week_detail.dart';
import 'package:wuselwall/features/board/ui/week_board_page.dart';
import 'package:wuselwall/features/home/ui/register_home_page.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/meals/ui/board_meal_row.dart';
import 'package:wuselwall/features/rituals/application/ritual_providers.dart';
import 'package:wuselwall/features/rituals/domain/countdown.dart';
import 'package:wuselwall/features/rituals/ui/countdown_widgets.dart';
import 'package:wuselwall/features/school/ui/child_week_detail.dart';
import 'package:wuselwall/features/shopping/ui/wall_shopping.dart';
import 'package:wuselwall/features/tasks/ui/board_open_tasks.dart';

// The wall as a shell (ADR-024): it reads its slots and names no module. Every module
// that shows on the wall has its part there while it is on, and none of it while it is
// off; the wall itself (header, presence, appointments, footer) always stays.
// Test data in the reference household's shape; nothing below is logic.

String _iso(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Map<String, Object?> _boardJson() => {
  'week_start': '2026-10-12',
  'today': '2026-10-14',
  'generated_at': '2026-10-14T14:05:00',
  'settings': {
    'day_parts': ['12:00', '17:00'],
    'member_label': 'name',
  },
  'members': [
    {'id': 'emma', 'display_name': 'Emma', 'color': '#7B3FE4', 'kind': 'child'},
    {
      'id': 'julia',
      'display_name': 'Julia',
      'color': '#D9622B',
      'kind': 'adult',
      'baseline': {'state': 'home_office', 'label': 'zu Hause'},
    },
  ],
  'presence': <Object>[],
  'timetables': <Object>[],
  'days': [
    for (var i = 0; i < 7; i++)
      {
        'date': _iso(DateTime(2026, 10, 12 + i)),
        'events': [
          if (i == 2)
            {
              'id': 'z',
              'title': 'Zahnarzt',
              'starts': '16:00',
              'ends': '16:30',
              'attendee_ids': ['emma'],
              'key': true,
              'tentative': false,
            },
        ],
        'busy_until': <Object>[],
        'school': [
          if (i < 5)
            {
              'member_id': 'emma',
              'starts': '08:00',
              'ends': '13:35',
              'notable': <String>[],
              'care_until': null,
              'care_label': null,
              'free': null,
              'holiday_name': null,
              'lessons': <Object>[],
            },
        ],
        'meal': {
          'slot': 'dinner',
          'time': '18:30',
          'title': 'Suppe $i',
          'cook_id': 'julia',
          'eating': ['julia', 'emma'],
          'guests': 0,
        },
      },
  ],
  'open_tasks': [
    {'member_id': 'emma', 'count': 2},
  ],
  'shopping_count': 17,
};

final _snapshot = BoardSnapshot(
  board: WeekBoard.fromJson(_boardJson()),
  fetchedAt: DateTime(2026, 10, 14, 14, 4),
);

class _FixedBoard extends BoardNotifier {
  @override
  BoardSnapshot build() => _snapshot;
}

class _FixedNight extends NightNotifier {
  _FixedNight(this.night);

  final bool night;

  @override
  bool build() => night;
}

/// The modules of the app without the ones in [off], and [extra] after them.
List<FamilyModule> _modules({
  Set<String> off = const {},
  List<FamilyModule> extra = const [],
}) => [
  for (final m in familyModules)
    if (!off.contains(m.id)) m,
  ...extra,
];

/// Vorfreude has one countdown, so the rituals draw their part of the footer.
final _countdowns = [
  Countdown(
    kind: CountdownKind.event,
    date: DateTime(2026, 10, 24),
    title: 'Zoo',
    iconKey: 'zoo',
  ),
];

List<Override> _overrides(
  List<FamilyModule> modules, {
  bool night = false,
  List<Countdown>? countdowns,
}) => [
  familyModulesProvider.overrideWithValue(modules),
  countdownsProvider.overrideWithValue(countdowns ?? _countdowns),
  boardProvider.overrideWith(_FixedBoard.new),
  nowProvider.overrideWithValue(DateTime(2026, 10, 14, 14, 5)),
  nightProvider.overrideWith(() => _FixedNight(night)),
];

Future<void> _pumpBoard(
  WidgetTester t,
  List<FamilyModule> modules, {
  bool night = false,
  List<Countdown>? countdowns,
}) async {
  t.view.physicalSize = const Size(1280, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    ProviderScope(
      overrides: _overrides(modules, night: night, countdowns: countdowns),
      child: MaterialApp(
        theme: AppTheme.build(UiRegister.kiosk, Shade.light),
        localizationsDelegates: localizationsDelegates,
        supportedLocales: supportedLocales,
        locale: const Locale('de'),
        home: const Scaffold(body: SafeArea(child: WeekBoardPage())),
      ),
    ),
  );
  await t.pump();
}

/// The kiosk home as the app shows it, the other way the wall is reached.
Future<void> _pumpKiosk(WidgetTester t, List<FamilyModule> modules) async {
  t.view.physicalSize = const Size(1280, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        ..._overrides(modules),
        deviceKeyProvider.overrideWithValue((
          deviceId: 'kiosk-1',
          deviceClass: DeviceClass.kiosk,
          profileId: null,
        )),
        deviceRegisterProvider.overrideWithValue(UiRegister.kiosk),
      ],
      child: MaterialApp(
        theme: AppTheme.build(UiRegister.kiosk, Shade.light),
        localizationsDelegates: localizationsDelegates,
        supportedLocales: supportedLocales,
        locale: const Locale('de'),
        home: const RegisterHomePage(register: UiRegister.kiosk),
      ),
    ),
  );
  await t.pump();
}

/// Taps the child's name in the presence rows and lets the detail open.
Future<void> _tapChild(WidgetTester t) async {
  await t.tap(
    find.descendant(of: find.byType(PresenceRows), matching: find.text('Emma')),
  );
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

/// Each module's part of the wall, found by what it draws.
final _parts = <String, Finder Function()>{
  'tasks': () => find.byType(BoardOpenTasksTile),
  'shopping': () => find.byType(BoardShoppingTile),
  'meals': () => find.byType(MealRow),
  'rituals': () => find.byType(BoardCountdowns),
};

void main() {
  group('the wall with every module on', () {
    testWidgets('shows each module\'s part', (t) async {
      await _pumpBoard(t, _modules());
      expect(t.takeException(), isNull);
      for (final MapEntry(key: id, value: part) in _parts.entries) {
        expect(part(), findsOneWidget, reason: id);
      }
      expect(find.byType(BoardNextUp), findsOneWidget);

      // The Stundenplan answers a child's name.
      await _tapChild(t);
      expect(find.byType(ChildWeekDetailBody), findsOneWidget);
      expect(find.byType(MemberWeekDetailBody), findsNothing);
    });
  });

  group('a module switched off', () {
    for (final id in _parts.keys) {
      testWidgets('$id: its part is gone and the rest stays', (t) async {
        await _pumpBoard(t, _modules());
        final header = t.getRect(find.byType(BoardHeader));
        final presence = t.getRect(find.byType(PresenceRows));
        final footer = t.getRect(find.byType(BoardFooter));
        final appointments = t.getRect(find.byType(TermineRows));
        final meal = t.getRect(find.byType(MealRow));

        await _pumpBoard(t, _modules(off: {id}));
        expect(t.takeException(), isNull);
        expect(_parts[id]!(), findsNothing);
        for (final MapEntry(key: other, value: part) in _parts.entries) {
          if (other != id) expect(part(), findsOneWidget, reason: other);
        }
        // The wall's own bands keep their place; the footer's entries share the bar
        // anew (the middle takes what a missing entry leaves), at the same height.
        expect(t.getRect(find.byType(BoardHeader)), header);
        expect(t.getRect(find.byType(PresenceRows)), presence);
        expect(t.getRect(find.byType(BoardFooter)), footer);
        if (id != 'meals') expect(t.getRect(find.byType(MealRow)), meal);
        if (id == 'meals') {
          // No zone under the appointments: they take its room, down to the footer.
          final rect = t.getRect(find.byType(TermineRows));
          expect(rect.top, appointments.top);
          expect(rect.height, greaterThan(appointments.height));
          expect(rect.bottom, t.getRect(find.byType(BoardFooter)).top);
        } else {
          expect(t.getRect(find.byType(TermineRows)), appointments);
        }
      });
    }

    testWidgets('school: a child\'s name opens their week like an adult\'s', (
      t,
    ) async {
      await _pumpBoard(t, _modules(off: {'school'}));
      expect(t.takeException(), isNull);
      for (final MapEntry(key: id, value: part) in _parts.entries) {
        expect(part(), findsOneWidget, reason: id);
      }
      await _tapChild(t);
      expect(t.takeException(), isNull);
      expect(find.byType(ChildWeekDetailBody), findsNothing);
      expect(find.byType(MemberWeekDetailBody), findsOneWidget);
    });
  });

  group('with every module off', () {
    for (final (name, pump) in [
      ('the week board page', _pumpBoard),
      ('the kiosk home', _pumpKiosk),
    ]) {
      testWidgets('$name shows the wall\'s own parts and nothing else', (
        t,
      ) async {
        await pump(t, const <FamilyModule>[]);
        expect(t.takeException(), isNull);
        for (final MapEntry(key: id, value: part) in _parts.entries) {
          expect(part(), findsNothing, reason: id);
        }
        expect(find.byType(BoardHeader), findsOneWidget);
        expect(find.byType(BoardNextUp), findsOneWidget);
        expect(find.byType(PresenceRows), findsOneWidget);
        expect(find.byType(TermineRows), findsOneWidget);
        // Nothing for the footer to show, and not night: no bar.
        expect(find.byType(BoardFooter), findsOneWidget);
        expect(t.getSize(find.byType(BoardFooter)).height, 0);
        expect(find.text('Zahnarzt'), findsWidgets);
      });
    }
  });

  group('the wall reads its slots', () {
    Finder mark(String place) => find.byKey(ValueKey('marker-$place'));
    Widget markerOf(String place) =>
        SizedBox(key: ValueKey('marker-$place'), width: 40, height: 40);
    final opened = <String>[];
    final probe = FamilyModule(
      id: 'probe',
      name: (_) => 'probe',
      description: (_) => 'probe',
      icon: Icons.extension,
      contributions: [
        boardHeaderMiddleSlot.add((context, ref) => markerOf('header')),
        boardFooterSlot.add((
          place: BoardFooterPlace.start,
          build: (context, ref, board) => markerOf('start'),
        )),
        boardFooterSlot.add((
          place: BoardFooterPlace.middle,
          build: (context, ref, board) => markerOf('middle'),
        )),
        boardFooterSlot.add((
          place: BoardFooterPlace.end,
          build: (context, ref, board) => markerOf('end'),
        )),
        // Nothing to show: no entry and no gap.
        boardFooterSlot.add((
          place: BoardFooterPlace.start,
          build: (context, ref, board) => null,
        )),
        boardZoneSlot.add(
          (frame) => SizedBox.expand(
            key: const ValueKey('marker-zone'),
            child: Text('${frame.board.days.length}'),
          ),
        ),
        boardChildWeekSlot.add((context, board, childId) async {
          opened.add(childId);
        }),
      ],
    );

    testWidgets('a module\'s markers stand where the slots are', (t) async {
      opened.clear();
      await _pumpBoard(t, [probe]);
      expect(t.takeException(), isNull);

      // The header's middle, in place of the next-up line.
      expect(
        find.descendant(of: find.byType(BoardHeader), matching: mark('header')),
        findsOneWidget,
      );
      expect(find.byType(BoardNextUp), findsNothing);

      // The footer: start, middle, end from left to right.
      for (final place in ['start', 'middle', 'end']) {
        expect(
          find.descendant(of: find.byType(BoardFooter), matching: mark(place)),
          findsOneWidget,
          reason: place,
        );
      }
      final start = t.getRect(mark('start'));
      final middle = t.getRect(mark('middle'));
      final end = t.getRect(mark('end'));
      // The start entry is first, after the bar's 16 px padding.
      expect(start.left, t.getRect(find.byType(BoardFooter)).left + 16);
      expect(middle.left, greaterThan(start.right));
      expect(end.left, greaterThan(middle.right));

      // The zone under the appointments, down to the footer.
      final zone = t.getRect(mark('zone'));
      expect(zone.top, greaterThan(t.getRect(find.byType(TermineRows)).bottom));
      expect(zone.bottom, t.getRect(find.byType(BoardFooter)).top);
      expect(find.text('7'), findsOneWidget);

      // A child's name opens what the module offers.
      await _tapChild(t);
      expect(opened, ['emma']);
      expect(find.byType(MemberWeekDetailBody), findsNothing);
    });

    testWidgets('the modules\' parts come after the probe\'s by order', (
      t,
    ) async {
      await _pumpBoard(t, _modules(extra: [probe]));
      expect(t.takeException(), isNull);
      // The rituals' table question is not due, so the probe's header marker shows.
      expect(mark('header'), findsOneWidget);
      // Two zones share the room under the appointments: the meal first.
      expect(
        t.getRect(mark('zone')).top,
        greaterThan(t.getRect(find.byType(MealRow)).bottom),
      );
    });
  });

  group('the footer without anything to show', () {
    // A module with one footer entry, at the start; and one whose entry exists but
    // has nothing to show, which counts as absent.
    FamilyModule probe(String id, {required bool shows}) => FamilyModule(
      id: id,
      name: (_) => id,
      description: (_) => id,
      icon: Icons.extension,
      contributions: [
        boardFooterSlot.add((
          place: BoardFooterPlace.start,
          build: (context, ref, board) => shows
              ? const SizedBox(
                  key: ValueKey('marker-start'),
                  width: 40,
                  height: 40,
                )
              : null,
        )),
      ],
    );
    final night = find.descendant(
      of: find.byType(BoardFooter),
      matching: find.byIcon(Icons.nightlight_round),
    );
    // The board at 1280 x 800 as it has always been laid out with a bar: the footer
    // is the bottom 56 px and the appointments end on top of it.
    const bar = Rect.fromLTRB(0, 744, 1280, 800);
    const presence = Rect.fromLTRB(0, 136, 1280, 248);
    const appointments = Rect.fromLTRB(0, 306, 1280, 744);

    for (final (name, modules) in [
      ('no module', const <FamilyModule>[]),
      ('an entry with nothing to show', [probe('empty', shows: false)]),
    ]) {
      testWidgets('$name: no bar, the appointments take its room', (t) async {
        await _pumpBoard(t, modules);
        expect(t.takeException(), isNull);
        expect(t.getSize(find.byType(BoardFooter)).height, 0);
        expect(night, findsNothing);
        expect(t.getRect(find.byType(PresenceRows)), presence);
        // The 56 px of the bar go to the appointments, down to the canvas's end.
        expect(
          t.getRect(find.byType(TermineRows)),
          Rect.fromLTRB(0, 306, 1280, 744 + BoardFooter.height),
        );
      });
    }

    testWidgets('at night the bar stays, with the night sign', (t) async {
      await _pumpBoard(t, const <FamilyModule>[], night: true);
      expect(t.takeException(), isNull);
      expect(night, findsOneWidget);
      expect(t.getRect(find.byType(BoardFooter)), bar);
      expect(t.getRect(find.byType(PresenceRows)), presence);
      expect(t.getRect(find.byType(TermineRows)), appointments);
    });

    testWidgets('one entry: the bar and the layout as before', (t) async {
      await _pumpBoard(t, [
        probe('empty', shows: false),
        probe('one', shows: true),
      ]);
      expect(t.takeException(), isNull);
      expect(night, findsNothing);
      expect(t.getRect(find.byType(BoardFooter)), bar);
      expect(t.getRect(find.byType(PresenceRows)), presence);
      expect(t.getRect(find.byType(TermineRows)), appointments);
      // The entry stands where it always stood, after the bar's 16 px padding.
      expect(
        t.getRect(find.byKey(const ValueKey('marker-start'))).left,
        bar.left + 16,
      );
    });

    testWidgets('the rituals without a countdown: no bar', (t) async {
      await _pumpBoard(
        t,
        _modules(off: {'tasks', 'shopping', 'meals', 'school'}),
        countdowns: const [],
      );
      expect(t.takeException(), isNull);
      expect(find.byType(BoardCountdowns), findsNothing);
      expect(t.getSize(find.byType(BoardFooter)).height, 0);
    });
  });
}
