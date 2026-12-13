import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/theme/night.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/board/application/board_slots.dart';
import 'package:wuselwall/features/board/ui/board_idle.dart';

// The family display's idle time (specs/32 "The wall's slideshow", `board.idle`): the
// display owns the timer, the touch that ends the cover and the night rule; a module
// gives the minutes and the cover.

class _Night extends NightNotifier {
  @override
  bool build() => false;

  void set({required bool night}) => state = night;
}

final _minutes = NotifierProvider<_Minutes, int?>(_Minutes.new);

class _Minutes extends Notifier<int?> {
  @override
  int? build() => 5;

  void set(int? minutes) => state = minutes;
}

VoidCallback? _coverEnds;

final _module = FamilyModule(
  id: 'cover',
  name: (_) => 'Cover',
  description: (_) => '',
  icon: Icons.photo,
  contributions: [
    boardIdleSlot.add((
      minutes: (ref) => ref.watch(_minutes),
      build: (context, onEnd) {
        _coverEnds = onEnd;
        return const ColoredBox(
          color: Color(0xFF000000),
          child: Center(child: Text('cover')),
        );
      },
    )),
  ],
);

final _active = ValueNotifier(true);
var _taps = 0;

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  BoardIdleTiming timing = const BoardIdleTiming(),
  List<FamilyModule>? modules,
}) async {
  _active.value = true;
  _taps = 0;
  final container = ProviderContainer(
    overrides: [
      enabledModulesProvider.overrideWithValue(modules ?? [_module]),
      nightProvider.overrideWith(_Night.new),
      boardIdleTimingProvider.overrideWithValue(timing),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: ValueListenableBuilder(
          valueListenable: _active,
          builder: (context, active, _) => BoardIdleHost(
            active: active,
            child: Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => _taps++,
                  child: const Text('week'),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  return container;
}

const _minute = Duration(minutes: 1);
final _cover = find.text('cover');

void main() {
  testWidgets('the cover comes after the module\'s minutes without a touch', (
    tester,
  ) async {
    await _pump(tester);
    await tester.pump(_minute * 4 + const Duration(seconds: 59));
    expect(_cover, findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(_cover, findsOneWidget);
    // It stays until someone touches the display.
    await tester.pump(_minute * 60);
    expect(_cover, findsOneWidget);
  });

  testWidgets('a touch counts from zero again', (tester) async {
    await _pump(tester);
    await tester.pump(_minute * 4);
    await tester.tap(find.text('week'));
    expect(_taps, 1);
    await tester.pump(_minute * 4);
    expect(_cover, findsNothing);
    // A finger that only moves counts as well.
    final gesture = await tester.startGesture(const Offset(20, 20));
    await tester.pump(_minute * 4);
    await gesture.moveBy(const Offset(0, 30));
    await gesture.up();
    await tester.pump(_minute * 4);
    expect(_cover, findsNothing);
    await tester.pump(_minute);
    expect(_cover, findsOneWidget);
  });

  testWidgets('a touch ends the cover and does not reach the week', (
    tester,
  ) async {
    await _pump(tester);
    await tester.pump(_minute * 5);
    expect(_cover, findsOneWidget);
    // Right where the week's button is.
    await tester.tapAt(tester.getCenter(find.text('week')));
    await tester.pump();
    expect(_cover, findsNothing);
    expect(_taps, 0);
    // The next touch is the week's again, and the time counts from zero.
    await tester.tap(find.text('week'));
    expect(_taps, 1);
    await tester.pump(_minute * 5);
    expect(_cover, findsOneWidget);
  });

  testWidgets('it does not start at night and ends when the night begins', (
    tester,
  ) async {
    final container = await _pump(tester);
    final night = container.read(nightProvider.notifier) as _Night
      ..set(night: true);
    await tester.pump();
    await tester.pump(_minute * 30);
    expect(_cover, findsNothing);

    // In the morning the time counts from zero.
    night.set(night: false);
    await tester.pump();
    await tester.pump(_minute * 4);
    expect(_cover, findsNothing);
    await tester.pump(_minute);
    expect(_cover, findsOneWidget);

    night.set(night: true);
    await tester.pump();
    expect(_cover, findsNothing);
  });

  testWidgets('it does not start while a detail or a sheet is open', (
    tester,
  ) async {
    await _pump(tester);
    await tester.pump(_minute * 3);
    _active.value = false;
    await tester.pump();
    await tester.pump(_minute * 30);
    expect(_cover, findsNothing);
    // Closed again: the whole time from then on.
    _active.value = true;
    await tester.pump();
    await tester.pump(_minute * 4);
    expect(_cover, findsNothing);
    await tester.pump(_minute);
    expect(_cover, findsOneWidget);
    // Something opening above the display takes the cover away.
    _active.value = false;
    await tester.pump();
    expect(_cover, findsNothing);
  });

  testWidgets('the module decides the minutes; without any there is no cover', (
    tester,
  ) async {
    final container = await _pump(tester);
    container.read(_minutes.notifier).set(2);
    await tester.pump();
    await tester.pump(_minute * 2);
    expect(_cover, findsOneWidget);
    // Switched off while it shows.
    container.read(_minutes.notifier).set(null);
    await tester.pump();
    expect(_cover, findsNothing);
    await tester.pump(_minute * 90);
    expect(_cover, findsNothing);
  });

  testWidgets('no module, no cover', (tester) async {
    await _pump(tester, modules: const []);
    await tester.pump(_minute * 90);
    expect(_cover, findsNothing);
  });

  testWidgets('a cover with nothing more to show ends itself', (tester) async {
    await _pump(tester);
    await tester.pump(_minute * 5);
    expect(_cover, findsOneWidget);
    _coverEnds!();
    await tester.pump();
    expect(_cover, findsNothing);
    // Tried again after the next idle time.
    await tester.pump(_minute * 5);
    expect(_cover, findsOneWidget);
  });

  testWidgets('the length of a minute and a covered start can be set', (
    tester,
  ) async {
    await _pump(
      tester,
      timing: const BoardIdleTiming(
        minute: Duration(seconds: 1),
        startCovered: true,
      ),
    );
    expect(_cover, findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pump();
    expect(_cover, findsNothing);
    await tester.pump(const Duration(seconds: 5));
    expect(_cover, findsOneWidget);
  });
}
