import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/app/theme/appearance.dart';
import 'package:wuselwall/app/theme/palette.dart';
import 'package:wuselwall/core/error/failure.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/home/ui/register_home_page.dart';
import 'package:wuselwall/features/household/application/functions_choice.dart';
import 'package:wuselwall/features/household/data/functions_choice_store.dart';
import 'package:wuselwall/features/household/ui/functions_page.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/settings/domain/household_setting.dart';
import 'package:wuselwall/l10n/generated/app_localizations.dart';

import '../support/fake_tasks.dart';
import '../support/fakes.dart';
import '../support/module_settings.dart';

// "Choosing the functions" (specs/20, issue #344): the one screen after H2 on the device
// that created the family.

FamilyModule _module(String id, {Set<String> requires = const {}}) =>
    FamilyModule(
      id: id,
      name: (_) => 'Modul $id',
      description: (_) => 'Was $id tut.',
      icon: Icons.extension,
      requires: requires,
    );

const _server = 'http://localhost';
const _user = 'user-1';
final _de = lookupAppLocalizations(const Locale('de'));

typedef _Pumped = ({
  ProviderContainer container,
  FakeTasksApi api,
  MemoryFunctionsChoiceStore store,
});

/// The app on the founder's phone, signed in and in the family, with [settings] as the
/// server's catalogue (every switch, on by default, unless given).
Future<_Pumped> _pump(
  WidgetTester t, {
  List<Map<String, dynamic>>? settings,
  MemoryFunctionsChoiceStore? store,
  Size size = const Size(390, 844),
  Locale locale = const Locale('de'),
  List<FamilyModule>? modules,
  AppearanceStore? appearance,
  DeviceInfo? onDevice,
}) async {
  final api = FakeTasksApi(
    tables: {'settings': settings ?? moduleSettingRows()},
    replies: {'set_setting': null},
  );
  final owed = store ?? MemoryFunctionsChoiceStore(owed: true);
  final container = await pumpApp(
    t,
    size: size,
    locale: locale,
    tasks: api,
    overrides: [
      ...baseOverrides(
        identity: FakeIdentityRepository(current: onDevice ?? device()),
        functionsChoiceStore: owed,
        appearance: appearance,
      ),
      if (modules != null) familyModulesProvider.overrideWithValue(modules),
    ],
  );
  await t.pumpAndSettle();
  return (container: container, api: api, store: owed);
}

Finder _tile(String id) => find.byKey(ValueKey('function-$id'));

Future<bool> _isOn(WidgetTester t, String id) async {
  await _show(t, _tile(id));
  final data = t.getSemantics(_tile(id)).getSemanticsData();
  expect(data.flagsCollection.isToggled, isNot(Tristate.none));
  return data.flagsCollection.isToggled == Tristate.isTrue;
}

/// Scrolls the page until [finder] is built and on screen: a list builds only what is near.
Future<void> _show(WidgetTester t, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await t.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await t.ensureVisible(finder);
  await t.pumpAndSettle();
}

Future<void> _tap(WidgetTester t, Finder finder) async {
  await _show(t, finder);
  await t.pumpAndSettle();
  await t.tap(finder);
  await t.pumpAndSettle();
}

/// The `set_setting` calls: key → value.
Map<String, Object?> _written(FakeTasksApi api) => {
  for (final call in api.named('set_setting'))
    call.params!['p_key'] as String: call.params!['p_value'],
};

SettingEntry _entry(String key, {Object? value = true, String? profileId}) =>
    SettingEntry(
      key: key,
      scope: profileId == null ? SettingScope.household : SettingScope.member,
      type: SettingType.boolean,
      constraints: const {},
      selfService: false,
      defaultValue: true,
      value: value,
      isDefault: value == true,
      profileId: profileId,
    );

void main() {
  group('the offer, from the manifests and the catalogue', () {
    final all = [_module('a'), _module('b'), _module('c')];

    test('only modules with a switch on the server, in the app order', () {
      final offers = functionOffers(all, [
        _entry('module.c'),
        _entry('module.a', value: false),
        _entry('module.zzz'), // a switch this app has no manifest for
        _entry('household.region'),
        _entry(
          'module.b',
          value: false,
          profileId: 'p1',
        ), // not a household row
      ]);
      expect([for (final o in offers) o.id], ['a', 'c']);
      expect([for (final o in offers) o.on], [false, true]);
    });

    test('a server older than the switches offers nothing', () {
      expect(functionOffers(all, [_entry('household.region')]), isEmpty);
    });

    test('changes are only what differs from the server', () {
      final offers = functionOffers(all, [
        _entry('module.a'),
        _entry('module.b', value: false),
        _entry('module.c'),
      ]);
      expect(functionChanges(offers, {'a', 'c'}), isEmpty);
      expect(functionChanges(offers, {'a', 'b'}), {'b': true, 'c': false});
    });
  });

  group('requires, from the manifests', () {
    final offered = [
      _module('a'),
      _module('b', requires: {'a'}),
      _module('c', requires: {'b'}),
      _module('d'),
      _module('e', requires: {'elsewhere'}),
    ];

    test('off takes every module that needs it along, however deep', () {
      final toggle = toggleFunction(offered, {'a', 'b', 'c', 'd'}, 'a');
      expect(toggle.selected, {'d'});
      expect([for (final m in toggle.alsoOff) m.id], ['b', 'c']);
      expect(toggle.alsoOn, isEmpty);
    });

    test('off of a module nobody needs changes nothing else', () {
      final toggle = toggleFunction(offered, {'a', 'b', 'c', 'd'}, 'd');
      expect(toggle.selected, {'a', 'b', 'c'});
      expect(toggle.alsoOff, isEmpty);
    });

    test('on brings what it needs, however deep', () {
      final toggle = toggleFunction(offered, {'d'}, 'c');
      expect(toggle.selected, {'a', 'b', 'c', 'd'});
      expect([for (final m in toggle.alsoOn) m.id], ['a', 'b']);
      expect(toggle.alsoOff, isEmpty);
    });

    test('a requirement the server has no switch for is left alone', () {
      final toggle = toggleFunction(offered, const {}, 'e');
      expect(toggle.selected, {'e'});
      expect(toggle.alsoOn, isEmpty);
    });

    testWidgets('the screen deselects the dependent one and says so', (
      t,
    ) async {
      final pumped = await _pump(
        t,
        modules: [
          _module('a'),
          _module('b', requires: {'a'}),
        ],
        settings: moduleSettingRows(ids: ['a', 'b']),
      );
      expect(await _isOn(t, 'a'), isTrue);
      expect(await _isOn(t, 'b'), isTrue);

      await _tap(t, _tile('a'));
      expect(await _isOn(t, 'a'), isFalse);
      expect(await _isOn(t, 'b'), isFalse);
      expect(
        find.text(_de.householdFunctionsAlsoOff(1, 'Modul b', 'Modul a')),
        findsOneWidget,
      );

      // Choosing b again brings a back, and says that too.
      await _tap(t, _tile('b'));
      expect(await _isOn(t, 'a'), isTrue);
      expect(await _isOn(t, 'b'), isTrue);
      expect(
        find.text(_de.householdFunctionsAlsoOn(1, 'Modul b', 'Modul a')),
        findsOneWidget,
      );
      await unmountApp(t, pumped.container);
    });
  });

  group('the screen', () {
    testWidgets('shows every module the server has, chosen as by default', (
      t,
    ) async {
      final semantics = t.ensureSemantics();
      final pumped = await _pump(t);
      expect(find.byType(FunctionsPage), findsOneWidget);
      // The question is the page's heading.
      expect(
        t.getSemantics(find.text(_de.householdFunctionsTitle)),
        isSemantics(label: _de.householdFunctionsTitle, isHeader: true),
      );
      // Each tile is one toggle: the name, the sentence and the state.
      final tasks = familyModules.firstWhere((m) => m.id == 'tasks');
      expect(
        t.getSemantics(_tile('tasks')),
        isSemantics(
          label: '${tasks.name(_de)}\n${tasks.description(_de)}',
          hasToggledState: true,
          isToggled: true,
          hasTapAction: true,
          hasFocusAction: true,
          isFocusable: true,
        ),
      );
      for (final id in allModuleIds) {
        expect(await _isOn(t, id), isTrue, reason: id);
      }
      await _show(t, find.text(_de.householdFunctionsLater));
      await unmountApp(t, pumped.container);
      semantics.dispose();
    });

    testWidgets('a module whose default is off is shown, not chosen', (
      t,
    ) async {
      final pumped = await _pump(
        t,
        settings: moduleSettingRows(defaults: {'trips': false}),
      );
      expect(await _isOn(t, 'trips'), isFalse);
      expect(await _isOn(t, 'tasks'), isTrue);
      await _tap(t, find.byKey(const ValueKey('functions-continue')));
      expect(pumped.api.named('set_setting'), isEmpty);
      expect(find.byType(RegisterHomePage), findsOneWidget);
      await unmountApp(t, pumped.container);
    });

    // Pocket money (specs/31) is off by default, also for a new family: offered with its
    // name and sentence, not chosen, and with its Swiss name in de-CH.
    for (final (locale, name) in [
      (const Locale('de'), 'Taschengeld'),
      (const Locale('de', 'CH'), 'Sackgeld'),
      (const Locale('en'), 'Pocket money'),
    ]) {
      testWidgets('pocket money is offered unchosen, in $locale as $name', (
        t,
      ) async {
        final semantics = t.ensureSemantics();
        final l10n = lookupAppLocalizations(locale);
        final pumped = await _pump(
          t,
          locale: locale,
          settings: moduleSettingRows(
            ids: [...allModuleIds, 'pocket_money'],
            defaults: {'pocket_money': false},
          ),
        );
        final money = familyModules.firstWhere((m) => m.id == 'pocket_money');
        expect(money.name(l10n), name);
        expect(await _isOn(t, 'pocket_money'), isFalse);
        expect(
          t.getSemantics(_tile('pocket_money')),
          isSemantics(
            label: '$name\n${money.description(l10n)}',
            hasToggledState: true,
            isToggled: false,
            hasTapAction: true,
            hasFocusAction: true,
            isFocusable: true,
          ),
        );
        for (final id in allModuleIds) {
          expect(await _isOn(t, id), isTrue, reason: id);
        }
        await _tap(t, find.byKey(const ValueKey('functions-continue')));
        expect(pumped.api.named('set_setting'), isEmpty);
        await unmountApp(t, pumped.container);
        semantics.dispose();
      });
    }

    testWidgets('choosing pocket money writes its switch on', (t) async {
      final pumped = await _pump(
        t,
        settings: moduleSettingRows(
          ids: [...allModuleIds, 'pocket_money'],
          defaults: {'pocket_money': false},
        ),
      );
      await _tap(t, _tile('pocket_money'));
      expect(await _isOn(t, 'pocket_money'), isTrue);
      await _tap(t, find.byKey(const ValueKey('functions-continue')));
      expect(_written(pumped.api), {'module.pocket_money': true});
      await unmountApp(t, pumped.container);
    });

    testWidgets('a module the server has no switch for is not shown', (
      t,
    ) async {
      final pumped = await _pump(
        t,
        settings: moduleSettingRows(
          ids: allModuleIds.where((id) => id != 'assistants').toList(),
        ),
      );
      expect(find.byType(FunctionsPage), findsOneWidget);
      expect(_tile('assistants'), findsNothing);
      expect(_tile('services'), findsOneWidget);
      await unmountApp(t, pumped.container);
    });

    testWidgets(
      'a server without the switches never shows it, and forgets it',
      (t) async {
        final pumped = await _pump(t, settings: const []);
        expect(find.byType(FunctionsPage), findsNothing);
        expect(find.byType(RegisterHomePage), findsOneWidget);
        expect(await pumped.store.isOwed(_server, _user), isFalse);
        await unmountApp(t, pumped.container);
      },
    );

    testWidgets('a tap toggles a tile', (t) async {
      final pumped = await _pump(t);
      await _tap(t, _tile('meals'));
      expect(await _isOn(t, 'meals'), isFalse);
      await _tap(t, _tile('meals'));
      expect(await _isOn(t, 'meals'), isTrue);
      await unmountApp(t, pumped.container);
    });

    testWidgets('continuing writes exactly the changed switches', (t) async {
      final pumped = await _pump(
        t,
        settings: moduleSettingRows(defaults: {'trips': false}),
      );
      await _tap(t, _tile('tasks'));
      await _tap(t, _tile('rituals'));
      await _tap(t, _tile('trips'));
      await _tap(t, find.byKey(const ValueKey('functions-continue')));

      expect(_written(pumped.api), {
        'module.tasks': false,
        'module.trips': true,
        'module.rituals': false,
      });
      for (final call in pumped.api.named('set_setting')) {
        expect(call.params!['p_actor'], guardianId);
        expect(call.params!['p_profile_id'], isNull);
        expect(call.params!['p_device_id'], isNull);
      }
      expect(find.byType(RegisterHomePage), findsOneWidget);
      expect(await pumped.store.isOwed(_server, _user), isFalse);
      await unmountApp(t, pumped.container);
    });

    testWidgets('continuing with nothing changed writes nothing', (t) async {
      final pumped = await _pump(t);
      await _tap(t, _tile('school'));
      await _tap(t, _tile('school'));
      await _tap(t, find.byKey(const ValueKey('functions-continue')));
      expect(pumped.api.named('set_setting'), isEmpty);
      expect(find.byType(RegisterHomePage), findsOneWidget);
      expect(await pumped.store.isOwed(_server, _user), isFalse);
      await unmountApp(t, pumped.container);
    });

    testWidgets(
      'a failed write keeps the choice, and lets them retry or go on',
      (t) async {
        final pumped = await _pump(t);
        pumped.api.failures['set_setting'] = const NetworkFailure();
        await _tap(t, _tile('shopping'));
        await _tap(t, find.byKey(const ValueKey('functions-continue')));

        expect(find.byType(FunctionsPage), findsOneWidget);
        expect(find.text(_de.householdFunctionsFailed), findsOneWidget);
        expect(await _isOn(t, 'shopping'), isFalse);
        expect(await pumped.store.isOwed(_server, _user), isTrue);

        // Retry: the server answers now.
        pumped.api.failures.remove('set_setting');
        await _tap(t, find.byKey(const ValueKey('functions-continue')));
        expect(pumped.api.named('set_setting'), hasLength(2));
        expect(_written(pumped.api), {'module.shopping': false});
        expect(find.byType(RegisterHomePage), findsOneWidget);
        await unmountApp(t, pumped.container);
      },
    );

    testWidgets('after a failure, Trotzdem weiter leaves for good', (t) async {
      final pumped = await _pump(t);
      pumped.api.failures['set_setting'] = const NetworkFailure();
      await _tap(t, _tile('shopping'));
      await _tap(t, find.byKey(const ValueKey('functions-continue')));
      await _tap(t, find.byKey(const ValueKey('functions-continue-anyway')));

      expect(find.byType(RegisterHomePage), findsOneWidget);
      expect(await pumped.store.isOwed(_server, _user), isFalse);
      await unmountApp(t, pumped.container);
    });

    for (final (name, size, scale) in [
      ('a narrow phone', const Size(320, 640), 1.0),
      ('large text on a phone', const Size(390, 844), 2.0),
    ]) {
      testWidgets('$name: one column, nothing cut, everything reachable', (
        t,
      ) async {
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final pumped = await _pump(t, size: size);
        expect(t.takeException(), isNull);
        await _show(t, _tile('school'));
        final first = t.getTopLeft(_tile('school'));
        await _show(t, _tile('tasks'));
        expect(t.getTopLeft(_tile('tasks')).dx, first.dx, reason: 'one column');
        expect(t.getSize(_tile('tasks')).width, lessThanOrEqualTo(size.width));
        expect(first.dx, greaterThanOrEqualTo(0));
        await _tap(t, _tile('assistants'));
        await _tap(t, find.byKey(const ValueKey('functions-continue')));
        expect(t.takeException(), isNull);
        expect(_written(pumped.api), {'module.assistants': false});
        await unmountApp(t, pumped.container);
      });
    }

    testWidgets('at the rail width the tiles stand in two columns', (t) async {
      final pumped = await _pump(t, size: const Size(1024, 768));
      expect(t.takeException(), isNull);
      final school = t.getRect(_tile('school'));
      final tasks = t.getRect(_tile('tasks'));
      expect(tasks.top, school.top, reason: 'one row');
      expect(tasks.left, greaterThan(school.right));
      expect(tasks.height, school.height, reason: 'a row of equal tiles');
      await unmountApp(t, pumped.container);
    });

    for (final locale in const [Locale('en'), Locale('fr'), Locale('es')]) {
      testWidgets('in ${locale.languageCode}, at large text', (t) async {
        t.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final l10n = lookupAppLocalizations(locale);
        final pumped = await _pump(t, locale: locale);
        expect(t.takeException(), isNull);
        expect(find.text(l10n.householdFunctionsTitle), findsOneWidget);
        await _show(t, find.text(l10n.householdFunctionsLater));
        await _show(t, find.text(l10n.householdFunctionsContinue));
        expect(t.takeException(), isNull);
        await unmountApp(t, pumped.container);
      });
    }

    for (final look in [
      ...Look.choices(Shade.light),
      ...Look.choices(Shade.dark),
    ]) {
      testWidgets('in ${look.name}, a tile reads in both states', (t) async {
        final pumped = await _pump(
          t,
          appearance: MemoryAppearanceStore(
            look.shade == Shade.light ? ThemeMode.light : ThemeMode.dark,
            Looks(
              light: look.shade == Shade.light ? look : Look.frisch,
              dark: look.shade == Shade.dark ? look : Look.blaueStunde,
              asked: true,
            ),
          ),
        );
        await _tap(t, _tile('meals'));
        for (final (id, on) in [('meals', false), ('tasks', true)]) {
          expect(await _isOn(t, id), on);
          final ground = t
              .widget<Material>(
                find
                    .descendant(of: _tile(id), matching: find.byType(Material))
                    .first,
              )
              .color!;
          final name = familyModules.firstWhere((m) => m.id == id).name(_de);
          final ink = t
              .widget<Text>(
                find.descendant(of: _tile(id), matching: find.text(name)),
              )
              .style!
              .color!;
          expect(
            _contrast(ink, ground),
            greaterThanOrEqualTo(4.5),
            reason: '${look.name} $id',
          );
        }
        await unmountApp(t, pumped.container);
      });
    }
  });

  group('once, on the device that created the family', () {
    testWidgets('a restart after continuing does not show it again', (t) async {
      final store = MemoryFunctionsChoiceStore(owed: true);
      var pumped = await _pump(t, store: store);
      expect(find.byType(FunctionsPage), findsOneWidget);
      await _tap(t, find.byKey(const ValueKey('functions-continue')));
      await unmountApp(t, pumped.container);

      pumped = await _pump(t, store: store);
      expect(find.byType(FunctionsPage), findsNothing);
      expect(find.byType(RegisterHomePage), findsOneWidget);
      await unmountApp(t, pumped.container);
    });

    testWidgets('a restart before continuing shows it again', (t) async {
      final store = MemoryFunctionsChoiceStore();
      await store.owe(_server, _user);
      var pumped = await _pump(t, store: store);
      expect(find.byType(FunctionsPage), findsOneWidget);
      await unmountApp(t, pumped.container);

      pumped = await _pump(t, store: store);
      expect(find.byType(FunctionsPage), findsOneWidget);
      await unmountApp(t, pumped.container);
    });

    testWidgets('a family that existed before never sees it', (t) async {
      final pumped = await _pump(t, store: MemoryFunctionsChoiceStore());
      expect(find.byType(FunctionsPage), findsNothing);
      expect(find.byType(RegisterHomePage), findsOneWidget);
      expect(
        pumped.container.read(routerProvider).state.matchedLocation,
        Routes.home,
      );
      await unmountApp(t, pumped.container);
    });

    testWidgets('another account on the same device is not asked', (t) async {
      final store = MemoryFunctionsChoiceStore();
      await store.owe(_server, 'someone-else');
      final pumped = await _pump(t, store: store);
      expect(find.byType(FunctionsPage), findsNothing);
      expect(find.byType(RegisterHomePage), findsOneWidget);
      await unmountApp(t, pumped.container);
    });

    testWidgets('a shared device is never asked', (t) async {
      final pumped = await _pump(
        t,
        onDevice: device(deviceClass: DeviceClass.shared),
      );
      expect(find.byType(FunctionsPage), findsNothing);
      await unmountApp(t, pumped.container);
    });
  });
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}
