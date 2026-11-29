import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/theme/app_theme.dart';
import 'package:wuselwall/app/theme/palette.dart';
import 'package:wuselwall/app/theme/ui_register.dart';
import 'package:wuselwall/core/matching/dictionary.dart';
import 'package:wuselwall/core/matching/matcher.dart' as wusel;
import 'package:wuselwall/core/matching/matching_providers.dart';
import 'package:wuselwall/core/text/suggest.dart';
import 'package:wuselwall/features/calendar/domain/event_icons.dart';
import 'package:wuselwall/features/calendar/ui/event_icon_picker.dart';
import 'package:wuselwall/l10n/generated/app_localizations.dart';
import 'package:wuselwall/l10n/generated/app_localizations_de.dart';
import 'package:wuselwall/l10n/generated/app_localizations_en.dart';
import 'package:wuselwall/l10n/generated/app_localizations_es.dart';
import 'package:wuselwall/l10n/generated/app_localizations_fr.dart';

final _de = AppLocalizationsDe();

/// The bundled dictionary, read from the file: the tests start without one
/// (flutter_test_config.dart).
final _dictionaries = MatchDictionaries.parse(
  File('assets/matching/dictionary.json').readAsStringSync(),
);
final _events = _dictionaries.byDomain['events']!;

List<String> _search(String query, [AppLocalizations? l10n]) =>
    searchEventIcons(
      query,
      nameOf: (key) => eventIconName(l10n ?? _de, key),
      words: _events,
      matcher: wusel.Matcher(_events),
    );

TextSuggestion _used(String icon, int count, DateTime last) =>
    TextSuggestion(text: icon, iconKey: icon, count: count, lastUsed: last);

void main() {
  group('the pictures', () {
    test('every picture is in exactly one group', () {
      final grouped = [for (final keys in eventIconsByGroup.values) ...keys];
      expect(grouped.toSet(), hasLength(grouped.length));
      expect(grouped.toSet(), eventIconKeys.toSet());
      expect(eventIconKeys, hasLength(158));
    });

    test('every picture is rendered at all three sizes', () {
      for (final key in eventIconKeys) {
        for (final dir in ['', '2.0x/', '3.0x/']) {
          expect(
            File('assets/emoji/events/$dir$key.png').existsSync(),
            isTrue,
            reason: '$dir$key',
          );
        }
      }
    });

    test('every picture has its own name in all four languages', () {
      for (final l10n in [
        AppLocalizationsDe(),
        AppLocalizationsEn(),
        AppLocalizationsFr(),
        AppLocalizationsEs(),
      ]) {
        for (final key in eventIconKeys.where((k) => k != 'star')) {
          expect(
            eventIconName(l10n, key),
            isNot(eventIconName(l10n, 'star')),
            reason: '${l10n.localeName} $key',
          );
        }
        for (final group in EventIconGroup.values) {
          expect(eventIconGroupName(l10n, group), isNotEmpty);
        }
      }
    });

    test('every group has a tab picture', () {
      for (final group in EventIconGroup.values) {
        expect(eventIconsByGroup[group], contains(eventIconTabPicture[group]));
      }
    });

    test('the common pictures are pictures', () {
      expect(eventIconKeys, containsAll(eventIconCommon));
      expect(eventIconCommon.length, greaterThanOrEqualTo(eventIconRowSize));
    });
  });

  group('the family\'s pictures', () {
    test('the most recent lead, then the most used', () {
      final family = familyEventIcons([
        _used('football', 30, DateTime(2026, 1, 1)),
        _used('cake', 2, DateTime(2026, 11, 20)),
        _used('piano', 1, DateTime(2026, 11, 28)),
        _used('doctor', 3, DateTime(2026, 11, 1)),
        _used('swim', 1, DateTime(2026, 11, 2)),
        _used('music', 12, DateTime(2025, 6, 1)),
        _used('haircut', 1, DateTime(2025, 1, 1)),
      ]);
      // Four most recent, then by count: football 30, music 12, haircut 1.
      expect(family, [
        'piano',
        'cake',
        'swim',
        'doctor',
        'football',
        'music',
        'haircut',
      ]);
    });

    test(
      'counts add up per picture; no picture or an unknown one is left out',
      () {
        final family = familyEventIcons([
          const TextSuggestion(text: 'Termin', count: 9),
          const TextSuggestion(text: 'Raumschiff', iconKey: 'rocket', count: 9),
          _used('cake', 1, DateTime(2026)),
          _used('cake', 1, DateTime(2026)),
        ]);
        expect(family, ['cake']);
      },
    );
  });

  group('the short row', () {
    test('without history it is the common pictures', () {
      expect(
        eventIconRow(family: const []),
        eventIconCommon.take(eventIconRowSize),
      );
    });

    test('the family\'s pictures come first, filled up with common ones', () {
      final row = eventIconRow(family: const ['piano', 'cake', 'christmas']);
      expect(row, hasLength(eventIconRowSize));
      expect(row.take(3), ['piano', 'cake', 'christmas']);
      // cake is not repeated.
      expect(row.toSet(), hasLength(row.length));
    });

    test(
      'a chosen picture not in it takes the last place, the others stay',
      () {
        final before = eventIconRow(family: const []);
        final row = eventIconRow(family: const [], selected: 'trumpet');
        expect(row, hasLength(eventIconRowSize));
        expect(row.last, 'trumpet');
        expect(
          row.take(eventIconRowSize - 1),
          before.take(eventIconRowSize - 1),
        );
        // One already in the row changes nothing.
        expect(eventIconRow(family: const [], selected: 'pizza'), before);
      },
    );
  });

  group('the search', () {
    test('finds a picture by the start of a word of its name', () {
      expect(_search('Weih').first, 'christmas');
      expect(_search('posaune').first, 'trumpet');
      expect(_search('flöte'), contains('flute'));
      expect(_search('FLOETE'), contains('flute'));
      expect(_search('noël', AppLocalizationsFr()).first, 'christmas');
    });

    test('finds a picture by the dictionary, in any language', () {
      expect(_search('Posaunenunterricht'), ['trumpet']);
      expect(_search('Samichlaus'), contains('nikolaus'));
      expect(_search('trombone'), contains('trumpet'));
      expect(_search('Klavierstunde'), contains('piano'));
      expect(_search('Friseur'), contains('haircut'));
      expect(_search('Coiffeur'), contains('haircut'));
      expect(_search('Ostern'), contains('easter'));
      expect(_search('Impf'), contains('vaccine'));
    });

    test('an empty query finds nothing, nonsense finds nothing', () {
      expect(_search('  '), isEmpty);
      expect(_search('xqzv'), isEmpty);
    });
  });

  group('the row and the chooser', () {
    Future<List<String?>> pump(
      WidgetTester t, {
      String? selected,
      List<String> family = const [],
    }) async {
      final picked = <String?>[];
      var current = selected;
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            familyEventIconsProvider.overrideWithValue(family),
            matchDictionariesProvider.overrideWith(
              (ref) async => _dictionaries,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.build(UiRegister.adult, Shade.light),
            locale: const Locale('de'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) => EventIconRow(
                  selected: current,
                  onPicked: (key) {
                    picked.add(key);
                    setState(() => current = key);
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      return picked;
    }

    Finder tile(String key) => find.byKey(ValueKey('event-icon-$key'));

    testWidgets('the row shows ten pictures, "no picture" and "Mehr"', (
      t,
    ) async {
      await pump(t, family: const ['christmas', 'piano']);
      for (final key in eventIconRow(family: const ['christmas', 'piano'])) {
        expect(tile(key), findsOneWidget);
      }
      expect(tile('none'), findsOneWidget);
      expect(find.text(_de.eventIconMore), findsOneWidget);
      expect(tile('trumpet'), findsNothing);
    });

    testWidgets('"Mehr" opens on the family\'s pictures, the groups as tabs '
        'at the bottom', (t) async {
      await pump(t, family: const ['christmas']);
      await t.tap(tile('more'));
      await t.pumpAndSettle();

      expect(find.text(_de.eventIconChooserTitle), findsOneWidget);
      expect(find.text(_de.eventIconGroup_family), findsWidgets);
      expect(
        find.byKey(const ValueKey('event-icon-choice-family-christmas')),
        findsOneWidget,
      );
      // Names under the pictures.
      expect(find.text(_de.eventIcon_christmas), findsWidgets);
      // A tab per group, and one for the family's pictures.
      expect(
        find.byKey(const ValueKey('event-icon-tab-family')),
        findsOneWidget,
      );
      for (final group in EventIconGroup.values) {
        expect(
          find.byKey(ValueKey('event-icon-tab-${group.name}')),
          findsOneWidget,
        );
      }

      // Each tab is named once for a screen reader ("Musik", then the tab bar's
      // own "Tab 6 von 8").
      final tabLabel = t
          .getSemantics(find.byKey(const ValueKey('event-icon-tab-music')))
          .label;
      expect(tabLabel, startsWith(_de.eventIconGroup_music));
      expect(_de.eventIconGroup_music.allMatches(tabLabel), hasLength(1));

      // A tab goes straight to its group.
      await t.tap(find.byKey(const ValueKey('event-icon-tab-music')));
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('event-icon-choice-music-trumpet')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('event-icon-choice-family-christmas')),
        findsNothing,
      );
    });

    testWidgets('a swipe goes on to the next group, and back', (t) async {
      await pump(t);
      await t.tap(tile('more'));
      await t.pumpAndSettle();
      // Without history the first group is the celebrations.
      expect(
        find.byKey(const ValueKey('event-icon-choice-celebrations-easter')),
        findsOneWidget,
      );
      final pages = find.byKey(const ValueKey('event-icon-pages'));

      await t.fling(pages, const Offset(-300, 0), 1000);
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('event-icon-choice-appointments-eye')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('event-icon-choice-celebrations-easter')),
        findsNothing,
      );

      await t.fling(pages, const Offset(300, 0), 1000);
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('event-icon-choice-celebrations-easter')),
        findsOneWidget,
      );
    });

    testWidgets('a chosen picture the family has not used opens its group', (
      t,
    ) async {
      await pump(t, selected: 'trumpet', family: const ['cake']);
      await t.tap(tile('more'));
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('event-icon-choice-music-trumpet')),
        findsOneWidget,
      );
    });

    testWidgets('a search finds the brass for "Posaune"; tapping takes it', (
      t,
    ) async {
      final picked = await pump(t);
      await t.tap(tile('more'));
      await t.pumpAndSettle();
      await t.enterText(
        find.byKey(const ValueKey('event-icon-search')),
        'Posaune',
      );
      await t.pumpAndSettle();
      expect(find.text(_de.eventIconGroup_celebrations), findsNothing);
      expect(find.byKey(const ValueKey('event-icon-tabs')), findsNothing);
      final trumpet = find.byKey(
        const ValueKey('event-icon-choice-search-trumpet'),
      );
      expect(trumpet, findsOneWidget);

      await t.tap(trumpet);
      await t.pumpAndSettle();
      expect(find.text(_de.eventIconChooserTitle), findsNothing);
      expect(picked, ['trumpet']);
      // The chosen picture shows in the row, in its last place.
      expect(tile('trumpet'), findsOneWidget);
    });

    testWidgets(
      'a search that finds nothing says so; closing keeps the choice',
      (t) async {
        final picked = await pump(t, selected: 'cake');
        await t.tap(tile('more'));
        await t.pumpAndSettle();
        await t.enterText(
          find.byKey(const ValueKey('event-icon-search')),
          'xqzv',
        );
        await t.pumpAndSettle();
        expect(find.text(_de.eventIconSearchEmpty('xqzv')), findsOneWidget);

        await t.tap(find.byType(CloseButton));
        await t.pumpAndSettle();
        expect(picked, isEmpty);
      },
    );

    testWidgets('"no picture" and a row picture are picked in place', (
      t,
    ) async {
      final picked = await pump(t, selected: 'cake');
      await t.tap(tile('pizza'));
      await t.pump();
      await t.tap(tile('none'));
      await t.pump();
      expect(picked, ['pizza', null]);
    });

    testWidgets('enlarged text fits the chooser\'s tiles', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await pump(t);
      await t.tap(tile('more'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  });
}
