import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/demo/demo_repositories.dart';
import 'package:wuselwall/features/settings/application/settings_groups.dart';
import 'package:wuselwall/features/settings/ui/setting_labels.dart';
import 'package:wuselwall/l10n/generated/app_localizations.dart';

FamilyModule _module(
  String id, {
  Set<String> requires = const {},
  List<Contribution<Object?>> contributions = const [],
}) => FamilyModule(
  id: id,
  name: (_) => id,
  description: (_) => id,
  icon: Icons.extension,
  requires: requires,
  contributions: contributions,
);

void main() {
  group('which modules are on', () {
    final all = [
      _module('a'),
      _module('b', requires: {'a'}),
      _module('c', requires: {'b'}),
      _module('d'),
    ];
    List<String> on(Map<String, bool> switches) => [
      for (final module in enabledModules(all, switches)) module.id,
    ];

    test('a module without a switch is on, as on an older server', () {
      expect(on(const {}), ['a', 'b', 'c', 'd']);
    });

    test(
      'a module that starts off stays off without its switch once settled',
      () {
        final late = FamilyModule(
          id: 'late',
          name: (_) => 'late',
          description: (_) => 'late',
          icon: Icons.extension,
          onWithoutSwitch: false,
        );
        final needsLate = _module('n', requires: {'late'});
        List<String> with_(Map<String, bool> switches) => [
          for (final m in enabledModules([...all, late, needsLate], switches))
            m.id,
        ];
        expect(with_(const {}), ['a', 'b', 'c', 'd']);
        expect(with_(const {'late': true}), ['a', 'b', 'c', 'd', 'late', 'n']);
        expect(with_(const {'late': false}), ['a', 'b', 'c', 'd']);
        // While the settings load every module counts as on: a link opened at the start
        // reaches its page.
        expect(
          [
            for (final m in enabledModules(
              [...all, late, needsLate],
              const {},
              settled: false,
            ))
              m.id,
          ],
          ['a', 'b', 'c', 'd', 'late', 'n'],
        );
        // Pocket money and the photos are such modules (specs/31, specs/32).
        expect(
          familyModules.where((m) => !m.onWithoutSwitch).map((m) => m.id),
          ['pocket_money', 'photos'],
        );
      },
    );

    test('a switch turns its module off and nothing else', () {
      expect(on({'d': false}), ['a', 'b', 'c']);
    });

    test('a module is off while one it requires is off, however deep', () {
      expect(on({'a': false}), ['d']);
      expect(on({'b': false}), ['a', 'd']);
    });

    test('requiring an unknown module or oneself in a circle is off', () {
      final odd = [
        _module('x', requires: {'nowhere'}),
        _module('y', requires: {'z'}),
        _module('z', requires: {'y'}),
        _module('ok'),
      ];
      expect([for (final m in enabledModules(odd, const {})) m.id], ['ok']);
    });
  });

  group('slots', () {
    const words = ModuleSlot<String>('test.words');
    const numbers = ModuleSlot<int>('test.numbers');

    test('a slot holds what the modules put in, by order then by module', () {
      final modules = [
        _module(
          'a',
          contributions: [words.add('late', order: 20), numbers.add(1)],
        ),
        _module('b', contributions: [words.add('early', order: 10)]),
        _module('c', contributions: [words.add('also late', order: 20)]),
      ];
      expect(slotValues(modules, words), ['early', 'late', 'also late']);
      expect(slotValues(modules, numbers), [1]);
      expect(slotValues(const <FamilyModule>[], words), isEmpty);
    });
  });

  group('the app\'s modules', () {
    final map = jsonDecode(
      File('../scripts/module-boundaries.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final mapped = map['modules'] as Map<String, dynamic>;

    test('are the modules of scripts/module-boundaries.json', () {
      expect({for (final m in familyModules) m.id}, mapped.keys.toSet());
      for (final module in familyModules) {
        final entry = mapped[module.id] as Map<String, dynamic>;
        expect(
          module.requires,
          (entry['requires'] as List).toSet(),
          reason: module.id,
        );
        expect(module.uses, (entry['uses'] as List).toSet(), reason: module.id);
      }
    });

    test('each has its switch in the catalogue, in Settings and a text', () {
      final keys = {for (final e in demoSettingCatalogue()) e.key};
      final placed = placedSettingKeys.toSet();
      for (final locale in AppLocalizations.supportedLocales) {
        final l10n = lookupAppLocalizations(locale);
        for (final module in familyModules) {
          expect(keys, contains(module.settingKey));
          expect(placed, contains(module.settingKey));
          expect(basicSettingKeys, contains(module.settingKey));
          final text = settingText(l10n, module.settingKey);
          expect(text.title, module.name(l10n));
          expect(text.help, startsWith(module.description(l10n)));
          expect(text.help, endsWith(l10n.moduleOffNote));
        }
      }
    });
  });

  group('settings of a module', () {
    final entries = demoSettingCatalogue();

    test('a module that is off has no settings group and no rows', () {
      final on = SettingsEnv(entries: entries, advanced: true, acting: 'p');
      final off = SettingsEnv(
        entries: entries,
        advanced: true,
        acting: 'p',
        modulesOff: const {'tasks', 'shopping', 'rituals'},
      );
      expect(visibleItemCount(SettingsGroup.tasks, on), greaterThan(0));
      expect(visibleItemCount(SettingsGroup.tasks, off), 0);
      expect(visibleItemCount(SettingsGroup.rituals, off), 0);
      expect(off.showsKey('household.kid_shopping'), isFalse);
      expect(off.showsKey('meals.wishes'), isFalse, reason: 'Wunschessen');
      expect(off.showsKey('meals.warm_meal.school_day'), isTrue);
      // The switches themselves stay, or nobody could switch it on again.
      expect(off.showsKey('module.tasks'), isTrue);
      expect(off.copyWith(advanced: false).modulesOff, off.modulesOff);
    });

    test('the functions are a section of the family group, in Basic', () {
      final basic = SettingsEnv(entries: entries);
      final section = visibleSections(
        SettingsGroup.family,
        basic,
      ).singleWhere((s) => s.id == SettingsSectionId.functions);
      expect(section.items, hasLength(familyModules.length));
    });

    test('a server without switches shows no functions section', () {
      final old = SettingsEnv(
        entries: [
          for (final e in entries)
            if (moduleOfSwitch(e.key) == null) e,
        ],
      );
      expect(
        visibleSections(
          SettingsGroup.family,
          old,
        ).where((s) => s.id == SettingsSectionId.functions),
        isEmpty,
      );
    });
  });
}
