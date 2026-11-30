import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/theme/app_theme.dart';
import 'package:wuselwall/app/theme/night.dart';
import 'package:wuselwall/app/theme/palette.dart';
import 'package:wuselwall/app/theme/ui_register.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/core/wusel/wusel.dart';
import 'package:wuselwall/features/board/application/board_providers.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/rituals/application/ritual_providers.dart';
import 'package:wuselwall/features/rituals/application/today_tradition_provider.dart';
import 'package:wuselwall/features/rituals/domain/countdown.dart';
import 'package:wuselwall/features/school/application/school_providers.dart';
import 'package:wuselwall/features/school/domain/school_models.dart';
import 'package:wuselwall/features/wusel/application/ambience.dart';
import 'package:wuselwall/features/wusel/application/wusel_settings.dart';
import 'package:wuselwall/features/wusel/application/wusel_slots.dart';
import 'package:wuselwall/features/wusel/ui/board_wusel.dart';
import 'package:wuselwall/l10n/generated/app_localizations_de.dart';

// Wusel and his sky as a shell (ADR-024): today's tradition and the countdown he waves
// for come from the rituals, the holidays of the Ferien ribbon from the school, through
// Wusel's slots. Birthdays are core and stay with every module off.

final _de = AppLocalizationsDe();

/// Thursday 15 October 2026: on the 15th the wall's lines are their first variants.
final _today = DateTime(2026, 10, 15);
final _morning = DateTime(2026, 10, 15, 6, 10);
final _midday = DateTime(2026, 10, 15, 11);

/// The autumn holidays end on Sunday 29 November 2026: the ribbon's last day.
final _lastDay = DateTime(2026, 11, 29, 18);

class _Day extends NightNotifier {
  @override
  bool build() => false;
}

List<FamilyModule> _without(String id) => [
  for (final m in familyModules)
    if (m.id != id) m,
];

FamilyModule _marker() => FamilyModule(
  id: 'marker',
  name: (_) => 'Marker',
  description: (_) => 'Marker',
  icon: Icons.extension,
  contributions: [
    wallWuselOccasionSlot.add((ref) => 'Marker-Fest'),
    wallWuselWaveSlot.add((ref) => 'marker-wave'),
    skyHolidaysSlot.add(
      (ref) => [
        (
          startsOn: DateTime(2026, 11, 16),
          endsOn: DateTime(2026, 11, 29),
          kind: 'holiday',
        ),
      ],
    ),
  ],
);

/// The wall's corner Wusel at [now], with [modules] in the app, a tradition today and a
/// countdown for tomorrow as the rituals have them.
Future<void> _pumpWusel(
  WidgetTester t, {
  required DateTime now,
  required List<FamilyModule> modules,
  List<Member> members = const [],
  Ambience ambience = const Ambience(phase: SkyPhase.day),
}) async {
  final overrides = <Override>[
    familyModulesProvider.overrideWithValue(modules),
    moduleSwitchesProvider.overrideWithValue(const {}),
    nowProvider.overrideWithValue(now),
    ritualTodayProvider.overrideWithValue(_today),
    nightProvider.overrideWith(_Day.new),
    nightHoursProvider.overrideWith((ref) => NightHours.standard),
    ambienceProvider.overrideWith((ref) => ambience),
    lighterDayProvider.overrideWith((ref) => const LighterDay()),
    uiRegisterProvider.overrideWithValue(UiRegister.kiosk),
    wuselTuftsProvider.overrideWith((ref) => const [Color(0xFF2E7D6B)]),
    wuselFrontTuftProvider.overrideWith((ref) => null),
    membersProvider.overrideWith((ref) async => members),
    todayTraditionProvider.overrideWith((ref) => 'Spieleabend'),
    countdownsProvider.overrideWith(
      (ref) => [
        Countdown(
          kind: CountdownKind.event,
          date: DateTime(2026, 10, 16),
          title: 'Zoo',
        ),
      ],
    ),
  ];
  await t.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: AppTheme.build(UiRegister.kiosk, Shade.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('de'),
        home: const Scaffold(
          body: Center(
            child: SizedBox(
              width: 1280,
              height: 72,
              child: BoardWusel(stale: false),
            ),
          ),
        ),
      ),
    ),
  );
  await t.pump();
}

WuselPose? _pose(WidgetTester t) =>
    t.widgetList<Wusel>(find.byType(Wusel)).singleOrNull?.pose;

Future<void> _unmount(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(minutes: 2));
}

/// The sky's Ferien ribbon on the autumn holidays' last day, with [modules].
Future<FerienEdge?> _ferienEdge(List<FamilyModule> modules) async {
  final container = ProviderContainer(
    overrides: [
      familyModulesProvider.overrideWithValue(modules),
      moduleSwitchesProvider.overrideWithValue(const {}),
      nowProvider.overrideWithValue(_lastDay),
      schoolDataProvider.overrideWith(
        (ref) async => SchoolData(
          schools: const [],
          periods: const [],
          terms: const [],
          subjects: const [],
          timetables: const [],
          lessons: const [],
          exceptions: const [],
          holidays: [
            HolidayRecord(
              id: 'h1',
              name: 'Herbstferien',
              startsOn: DateTime(2026, 11, 16),
              endsOn: DateTime(2026, 11, 29),
            ),
          ],
        ),
      ),
    ],
  );
  addTearDown(container.dispose);
  final edge = container.listen(ferienEdgeTodayProvider, (_, _) {});
  await pumpEventQueue();
  return edge.read();
}

void main() {
  group('the wall\'s Wusel', () {
    testWidgets('with every module on, names the tradition and waves', (
      t,
    ) async {
      await _pumpWusel(t, now: _morning, modules: familyModules);
      expect(find.text('Heute ist Spieleabend!'), findsOneWidget);
      await _unmount(t);

      await _pumpWusel(t, now: _midday, modules: familyModules);
      expect(_pose(t), WuselPose.wave);
      await _unmount(t);
    });

    testWidgets('without the rituals greets everyone and rests', (t) async {
      await _pumpWusel(t, now: _morning, modules: _without('rituals'));
      expect(find.text('Heute ist Spieleabend!'), findsNothing);
      expect(find.text(_de.wuselWallMorning1), findsOneWidget);
      await _unmount(t);

      await _pumpWusel(t, now: _midday, modules: _without('rituals'));
      expect(_pose(t), WuselPose.idle);
      await _unmount(t);
    });

    testWidgets('with every module off still greets and keeps the birthday', (
      t,
    ) async {
      await _pumpWusel(t, now: _morning, modules: const []);
      expect(find.text(_de.wuselWallMorning1), findsOneWidget);
      await _unmount(t);

      await _pumpWusel(t, now: _midday, modules: const []);
      expect(_pose(t), WuselPose.idle);
      await _unmount(t);

      // Birthdays are core: the party hat and the name, without any module.
      await _pumpWusel(
        t,
        now: _midday,
        modules: const [],
        members: [
          Member(
            id: 'p-paul',
            displayName: 'Paul',
            color: const Color(0xFF3366CC),
            role: Role.member,
            active: true,
            isChild: true,
            birthday: DateTime(2018, 10, 15),
          ),
        ],
        ambience: const Ambience(
          phase: SkyPhase.day,
          birthdays: [Color(0xFF3366CC)],
        ),
      );
      await t.pump();
      expect(find.text(_de.wuselFactBirthday('Paul')), findsOneWidget);
      expect(_pose(t), WuselPose.cheer);
      await _unmount(t);
    });

    testWidgets('a module\'s occasion and wave reach Wusel', (t) async {
      await _pumpWusel(t, now: _morning, modules: [_marker()]);
      expect(find.text('Heute ist Marker-Fest!'), findsOneWidget);
      await _unmount(t);

      await _pumpWusel(t, now: _midday, modules: [_marker()]);
      expect(_pose(t), WuselPose.wave);
      await _unmount(t);
    });
  });

  group('the sky\'s Ferien ribbon', () {
    test(
      'with every module on, the school\'s holidays mark the last day',
      () async {
        expect(await _ferienEdge(familyModules), FerienEdge.last);
      },
    );

    test('without the school there is no ribbon', () async {
      expect(await _ferienEdge(_without('school')), isNull);
    });

    test('without the rituals the ribbon stays', () async {
      expect(await _ferienEdge(_without('rituals')), FerienEdge.last);
    });

    test('with every module off there is none, and no error', () async {
      expect(await _ferienEdge(const []), isNull);
    });

    test('a module\'s holidays reach the ribbon', () async {
      expect(await _ferienEdge([_marker()]), FerienEdge.last);
    });
  });
}
