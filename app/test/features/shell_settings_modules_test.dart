// Einstellungen as a shell (ADR-024): a module's group, rows and search hits are there
// while it is on and gone while it is off; the rows a module draws come through
// `settingsTileSlot`, and leaving the server empties every module's device data.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/app/server_session.dart';
import 'package:wuselwall/core/config/app_config.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/core/server/server_info.dart';
import 'package:wuselwall/demo/demo_repositories.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/region/ui/holidays_page.dart';
import 'package:wuselwall/features/settings/application/settings_groups.dart';
import 'package:wuselwall/features/settings/application/settings_slots.dart';
import 'package:wuselwall/features/settings/application/settings_view.dart';
import 'package:wuselwall/features/settings/data/household_settings_repository.dart';
import 'package:wuselwall/features/settings/ui/settings_group_text.dart';
import 'package:wuselwall/features/settings/ui/settings_search.dart';
import 'package:wuselwall/features/shortcuts/ui/shortcuts_page.dart';
import 'package:wuselwall/features/trips/ui/trip_home_editor.dart';
import 'package:wuselwall/l10n/generated/app_localizations.dart';

import '../support/fake_trips.dart';
import '../support/fakes.dart';

final _de = lookupAppLocalizations(const Locale('de'));

/// The family's switches, changed by a test while the app runs.
class _Switches extends Notifier<Map<String, bool>> {
  // Every module on: those older than the switches by having none, pocket money and
  // the photos, which are off without their switch (specs/31, specs/32), by their own.
  @override
  Map<String, bool> build() => const {'pocket_money': true, 'photos': true};

  void set(String id, {required bool on}) => state = {...state, id: on};
}

/// Signs out like the real one, so the way to another server runs to its end.
class _Identity extends FakeIdentityRepository {
  _Identity({super.current});

  @override
  Future<void> signOutDevice() async {}
}

final _switches = NotifierProvider<_Switches, Map<String, bool>>(_Switches.new);

/// The group a module's settings fill alone: without the module it has no tile.
const _groupOf = {
  'tasks': SettingsGroup.tasks,
  'meals': SettingsGroup.meals,
  'shopping': SettingsGroup.shopping,
  'rituals': SettingsGroup.rituals,
  'pocket_money': SettingsGroup.pocketMoney,
  'photos': SettingsGroup.photos,
};

/// The rows a module adds to a core group, or draws in its own.
const _tilesOf = {
  'shopping': [SettingsTile.learnedWords],
  'rituals': [SettingsTile.familyQuestions],
  'trips': [SettingsTile.tripHome],
  'services': [SettingsTile.services],
  'assistants': [SettingsTile.shortcutKeys],
  'pocket_money': [SettingsTile.pocketMoney],
  'photos': [SettingsTile.photoSource],
};

Set<String> _modulesOf(SettingsItem item) => switch (item) {
  SettingKey(:final key) => modulesOfSettingKey(key),
  SettingTileItem(:final tile) => {?moduleOfSettingsTile(tile)},
};

/// Every row this device shows in Advanced, as `group/row`, with the modules it needs.
Map<String, Set<String>> _rows(SettingsEnv env) => {
  for (final group in visibleGroups(env))
    for (final section in visibleSections(group, env))
      for (final item in section.items)
        '${group.name}/${item.rowId}': _modulesOf(item),
};

Future<ProviderContainer> _app(
  WidgetTester t, {
  String? route,
  SettingsView view = SettingsView.advanced,
  List<Override> extra = const [],
  AppConfig? appConfig,
  DeviceInfo? current,
}) async {
  final container = await pumpApp(
    t,
    overrides: [
      ...baseOverrides(
        identity: _Identity(current: current ?? device()),
        trips: FakeTripsRepository(),
        settingsView: view,
        appConfig: appConfig,
      ),
      // The demo's catalogue, every setting at its default.
      householdSettingsRepositoryProvider.overrideWithValue(
        DemoHouseholdSettingsRepository(),
      ),
      moduleSwitchesProvider.overrideWith((ref) => ref.watch(_switches)),
      ...extra,
    ],
  );
  if (route != null) {
    container.read(routerProvider).go(route);
    await t.pumpAndSettle();
  }
  return container;
}

/// Reads the settings of this device while the page is up.
SettingsEnv _env(ProviderContainer c) {
  final sub = c.listen(settingsEnvProvider, (_, _) {});
  addTearDown(sub.close);
  return sub.read();
}

Future<void> _scrollTo(WidgetTester t, Finder finder) =>
    t.scrollUntilVisible(finder, 300, scrollable: find.byType(Scrollable).last);

void main() {
  group('each module off takes its group, rows and search hits along', () {
    testWidgets('with every module on, each module shows its part', (t) async {
      final c = await _app(t, route: Routes.settings);
      final env = _env(c);
      final groups = visibleGroups(env);
      for (final group in _groupOf.values) {
        expect(groups, contains(group));
      }
      final rows = _rows(env);
      for (final MapEntry(key: id, value: tiles) in _tilesOf.entries) {
        for (final tile in tiles) {
          expect(
            rows.keys.any((r) => r.endsWith('/${tile.name}')),
            isTrue,
            reason: '$id draws ${tile.name}',
          );
        }
      }
    });

    testWidgets('one module off at a time, while the app runs', (t) async {
      final c = await _app(t, route: Routes.settings);
      final all = _rows(_env(c));
      final allIndex = {
        for (final h in settingsSearchIndex(_de, _env(c)))
          '${h.group.name}/${h.item?.rowId}',
      };

      for (final module in familyModules) {
        final id = module.id;
        c.read(_switches.notifier).set(id, on: false);
        await t.pumpAndSettle();
        final env = _env(c);

        // Its group has no tile and no page to find.
        if (_groupOf[id] case final group?) {
          expect(visibleGroups(env), isNot(contains(group)), reason: id);
          expect(
            find.byKey(ValueKey('settings-group-${group.name}')),
            findsNothing,
            reason: id,
          );
        }
        // Its rows are gone and the rest is as it was.
        final rows = _rows(env);
        expect(rows.values.where((m) => m.contains(id)), isEmpty, reason: id);
        expect(rows.keys.toSet(), {
          for (final MapEntry(:key, :value) in all.entries)
            if (!value.contains(id)) key,
        }, reason: id);
        // The search finds none of it.
        final index = settingsSearchIndex(_de, env);
        for (final hit in index) {
          if (hit.item case final item?) {
            expect(_modulesOf(item), isNot(contains(id)), reason: hit.route);
          }
          if (_groupOf[id] case final group?) {
            expect(hit.group, isNot(group), reason: id);
          }
        }
        expect(
          {for (final h in index) '${h.group.name}/${h.item?.rowId}'},
          allIndex.where((name) {
            final row = all[name];
            final group = name.split('/').first;
            return !(row?.contains(id) ?? false) && group != _groupOf[id]?.name;
          }).toSet(),
          reason: id,
        );

        c.read(_switches.notifier).set(id, on: true);
        await t.pumpAndSettle();
        expect(_rows(_env(c)).keys.toSet(), all.keys.toSet(), reason: id);
      }
    });

    testWidgets('a module left out of the app shows nothing either', (t) async {
      final c = await _app(
        t,
        route: Routes.settings,
        extra: [
          familyModulesProvider.overrideWithValue([
            for (final m in familyModules)
              if (m.id != 'shopping') m,
          ]),
        ],
      );
      final env = _env(c);
      expect(visibleGroups(env), isNot(contains(SettingsGroup.shopping)));
      expect(_rows(env).values.where((m) => m.contains('shopping')), isEmpty);
    });

    testWidgets('with every module off Einstellungen still has its core', (
      t,
    ) async {
      final c = await _app(t, route: Routes.settings);
      for (final m in familyModules) {
        c.read(_switches.notifier).set(m.id, on: false);
      }
      await t.pumpAndSettle();
      final env = _env(c);
      expect(_rows(env).values.where((m) => m.isNotEmpty), isEmpty);
      expect(
        visibleGroups(env),
        containsAll([
          SettingsGroup.personal,
          SettingsGroup.family,
          SettingsGroup.calendar,
          SettingsGroup.devices,
          SettingsGroup.help,
        ]),
      );
      expect(
        find.byKey(const ValueKey('settings-group-family')),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
    });
  });

  group('the rows a module draws come through the slot', () {
    testWidgets('a module drawing a row puts it at the row\'s place', (
      t,
    ) async {
      // The rituals replaced by a module that draws only the questions' row.
      final marker = FamilyModule(
        id: 'rituals',
        name: (_) => 'marker',
        description: (_) => 'marker',
        icon: Icons.extension,
        contributions: [
          settingsTileSlot.add(
            SettingsTileContribution(
              SettingsTile.familyQuestions,
              (_) => const Text('marker row', key: ValueKey('marker-row')),
            ),
          ),
        ],
      );
      await _app(
        t,
        route: Routes.settingsRituals,
        extra: [
          familyModulesProvider.overrideWithValue([
            for (final m in familyModules) m.id == 'rituals' ? marker : m,
          ]),
        ],
      );
      await _scrollTo(t, find.byKey(const ValueKey('marker-row')));
      final row = find.byKey(const ValueKey('settings-row-familyQuestions'));
      expect(
        find.descendant(of: row, matching: find.text('marker row')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('family-questions')), findsNothing);
    });

    testWidgets('a row nobody draws is not there and not found', (t) async {
      final c = await _app(
        t,
        route: Routes.settingsRituals,
        extra: [
          familyModulesProvider.overrideWithValue([
            for (final m in familyModules)
              if (m.id == 'rituals')
                FamilyModule(
                  id: 'rituals',
                  name: m.name,
                  description: m.description,
                  icon: m.icon,
                )
              else
                m,
          ]),
        ],
      );
      final env = _env(c);
      expect(_rows(env), isNot(contains('rituals/familyQuestions')));
      expect(
        find.byKey(const ValueKey('settings-row-familyQuestions')),
        findsNothing,
      );
      expect(
        settingsSearchIndex(
          _de,
          env,
        ).where((h) => h.item?.rowId == SettingsTile.familyQuestions.name),
        isEmpty,
      );
    });

    testWidgets('leaving the server empties a module that is off as well', (
      t,
    ) async {
      final emptied = <String>[];
      FamilyModule leaving(FamilyModule m) => FamilyModule(
        id: m.id,
        name: m.name,
        description: m.description,
        icon: m.icon,
        contributions: [serverLeaveSlot.add((_) async => emptied.add(m.id))],
      );
      var left = false;
      final c = await _app(
        t,
        route: Routes.settingsServer,
        appConfig: AppConfig.forServer(
          const AppConfig(
            environment: 'test',
            supabaseUrl: 'http://localhost',
            supabasePublishableKey: 'key',
          ),
          ServerInfo(
            supabaseUrl: Uri.parse('https://family.example.org'),
            publishableKey: 'sb_publishable_abc',
            apiVersion: 1,
            minAppVersion: '1.0.0',
          ),
        ),
        extra: [
          familyModulesProvider.overrideWithValue([
            for (final m in familyModules)
              m.id == 'shopping' || m.id == 'meals' ? leaving(m) : m,
          ]),
          serverSessionProvider.overrideWithValue(
            ServerSession(leave: () async => left = true),
          ),
        ],
      );
      c.read(_switches.notifier).set('shopping', on: false);
      await t.pumpAndSettle();

      await t.tap(find.text(_de.settingsServerSwitch));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, _de.settingsServerSwitch));
      await t.pumpAndSettle();
      expect(emptied, unorderedEquals(['shopping', 'meals']));
      expect(left, isTrue);
    });
  });

  group('the Siri keys have a row (part 3)', () {
    final tile = find.byKey(const ValueKey('settings-shortcuts'));

    testWidgets('under Personal, in Advanced, opening the keys', (t) async {
      await _app(t, route: Routes.settingsPersonal);
      await _scrollTo(t, tile);
      expect(find.text(_de.moduleAssistantsName), findsOneWidget);
      expect(find.text(_de.shortcutSettingsSubtitle), findsOneWidget);
      await t.tap(tile);
      await t.pumpAndSettle();
      expect(find.byType(ShortcutsPage), findsOneWidget);
    });

    testWidgets('not in Basic, but the search finds it', (t) async {
      final c = await _app(
        t,
        route: Routes.settingsPersonal,
        view: SettingsView.basic,
      );
      expect(tile, findsNothing);
      final hit = settingsSearchIndex(
        _de,
        _env(c),
      ).singleWhere((h) => h.item?.rowId == SettingsTile.shortcutKeys.name);
      expect(hit.advancedOnly, isTrue);
      expect(hit.group, SettingsGroup.personal);
      expect(hit.title, _de.shortcutTitle);
    });

    testWidgets('gone while Siri and assistants are off', (t) async {
      final c = await _app(t, route: Routes.settingsPersonal);
      c.read(_switches.notifier).set('assistants', on: false);
      await t.pumpAndSettle();
      expect(tile, findsNothing);
      expect(find.text(_de.moduleAssistantsName), findsNothing);
    });

    testWidgets('not on the wall', (t) async {
      final c = await _app(t, current: device(deviceClass: DeviceClass.kiosk));
      final env = _env(c);
      expect(SettingsTile.shortcutKeys.visible(env), isFalse);
    });
  });

  group('Ferien have a row in Kalender & Schule (part 4)', () {
    final tile = find.byKey(const ValueKey('settings-school-holidays'));

    // Holidays are core (ADR-024): the row opens the family's own page, whatever is
    // switched off.
    testWidgets('opening the family\'s holidays page', (t) async {
      await _app(t, route: Routes.settingsCalendar);
      await _scrollTo(t, tile);
      expect(find.text(_de.schoolHolidays), findsOneWidget);
      await t.tap(tile);
      await t.pumpAndSettle();
      expect(find.byType(HolidaysPage), findsOneWidget);
      // Back returns to the settings.
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      expect(tile, findsOneWidget);
    });

    testWidgets('still there while the Stundenplan is off', (t) async {
      final c = await _app(t, route: Routes.settingsCalendar);
      c.read(_switches.notifier).set('school', on: false);
      await t.pumpAndSettle();
      await _scrollTo(t, tile);
      expect(tile, findsOneWidget);
      expect(_rows(_env(c)), contains('calendar/schoolHolidays'));
      await t.tap(tile);
      await t.pumpAndSettle();
      expect(find.byType(HolidaysPage), findsOneWidget);
    });
  });

  group('the trips\' home place has a row in Familie (part 5)', () {
    final tile = find.byKey(const ValueKey('settings-trip-home'));

    testWidgets('shows the place and opens the same editor', (t) async {
      await _app(t, route: Routes.settingsFamily, view: SettingsView.basic);
      await _scrollTo(t, tile);
      expect(find.text(_de.tripHomeSettingsTitle), findsOneWidget);
      expect(find.text(_de.tripHomeNotSet), findsOneWidget);
      await t.tap(tile);
      await t.pumpAndSettle();
      expect(find.byType(TripHomeEditor), findsOneWidget);
      expect(find.text(_de.tripHomeSet), findsOneWidget);
    });

    testWidgets('without Wetter und Karten as well', (t) async {
      final c = await _app(t, route: Routes.settingsFamily);
      c.read(_switches.notifier).set('services', on: false);
      await t.pumpAndSettle();
      await _scrollTo(t, tile);
      expect(tile, findsOneWidget);
    });

    testWidgets('gone while the trips are off', (t) async {
      final c = await _app(t, route: Routes.settingsFamily);
      c.read(_switches.notifier).set('trips', on: false);
      await t.pumpAndSettle();
      expect(tile, findsNothing);
      expect(_rows(_env(c)), isNot(contains('family/tripHome')));
    });

    testWidgets('gone on a server without the trips', (t) async {
      final c = await _app(
        t,
        route: Routes.settingsFamily,
        appConfig: AppConfig.forServer(
          const AppConfig(
            environment: 'test',
            supabaseUrl: 'http://localhost',
            supabasePublishableKey: 'key',
          ),
          ServerInfo(
            supabaseUrl: Uri.parse('https://family.example.org'),
            publishableKey: 'sb_publishable_abc',
            apiVersion: 1,
            minAppVersion: '1.0.0',
          ),
        ),
      );
      expect(tile, findsNothing);
      expect(_rows(_env(c)), isNot(contains('family/tripHome')));
    });
  });

  test('every row a module draws names its module', () {
    for (final tile in SettingsTile.values) {
      if (tile.drawnByModule) {
        expect(moduleOfSettingsTile(tile), isNotNull, reason: tile.name);
      }
    }
    // And every group's route is a settings page.
    for (final group in SettingsGroup.values) {
      expect(isSettingsPath(group.route), isTrue);
    }
    expect(demoSettingCatalogue(), isNotEmpty);
  });
}
