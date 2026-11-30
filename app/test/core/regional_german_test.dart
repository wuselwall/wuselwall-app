import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:wuselwall/app/app.dart' show localizationsDelegates;
import 'package:wuselwall/core/l10n/app_locale.dart';
import 'package:wuselwall/l10n/generated/app_localizations.dart';

// Regional German (specs/09): the family's country decides how German is written,
// and a person's own choice beats it.

void main() {
  Locale effective({
    Locale? chosen,
    List<Locale> device = const [Locale('de', 'DE')],
    String? country,
  }) => effectiveAppLocale(
    chosen: chosen,
    device: device,
    familyCountry: country,
  );

  test("German follows the family's country", () {
    expect(effective(country: 'CH'), const Locale('de', 'CH'));
    expect(effective(country: 'LI'), const Locale('de', 'CH'));
    expect(effective(country: 'AT'), const Locale('de', 'AT'));
    expect(effective(country: 'DE'), const Locale('de'));
  });

  test("without a family country, the device's region decides", () {
    expect(
      effective(device: const [Locale('de', 'CH')]),
      const Locale('de', 'CH'),
    );
    expect(effective(device: const [Locale('de')]), const Locale('de'));
    // A device in a language the app lacks falls back to German of Germany.
    expect(effective(device: const [Locale('it', 'CH')]), const Locale('de'));
  });

  test("a person's own variant beats the family's country", () {
    expect(
      effective(chosen: const Locale('de', 'DE'), country: 'CH'),
      const Locale('de'),
    );
    expect(
      effective(chosen: const Locale('de', 'AT'), country: 'CH'),
      const Locale('de', 'AT'),
    );
    // Plain German, chosen before there were variants, follows the family.
    expect(
      effective(chosen: const Locale('de'), country: 'CH'),
      const Locale('de', 'CH'),
    );
  });

  test('other languages have no variant', () {
    expect(
      effective(device: const [Locale('fr', 'CH')], country: 'CH'),
      const Locale('fr'),
    );
    expect(
      effective(chosen: const Locale('en'), country: 'AT'),
      const Locale('en'),
    );
  });

  test('each variant has its own words', () {
    final de = lookupAppLocalizations(const Locale('de'));
    final ch = lookupAppLocalizations(const Locale('de', 'CH'));
    final at = lookupAppLocalizations(const Locale('de', 'AT'));
    expect(de.tasksTitle, 'Aufgaben');
    expect(ch.tasksTitle, 'Ämtli');
    expect(at.tasksTitle, 'Aufgaben');
    expect(ch.close, 'Schliessen');
    expect(at.close, 'Schließen');
    expect(de.eventStarterSportsPractice, 'Sporttraining');
    expect(ch.eventStarterSportsPractice, 'Sporttraining');
    expect(de.eventStarterHoliday, 'Familienurlaub');
    expect(ch.eventStarterHoliday, 'Familienferien');
    expect(at.mealsSlotSnack, 'Jause');
    expect(ch.mealsSlotSnack, 'Zvieri');
  });

  test('the school templates use the school words of each country', () {
    final de = lookupAppLocalizations(const Locale('de'));
    final ch = lookupAppLocalizations(const Locale('de', 'CH'));
    final at = lookupAppLocalizations(const Locale('de', 'AT'));
    expect(
      [
        de.eventStarterSchoolTrip,
        de.eventStarterSchoolTest,
        de.eventStarterSportsDay,
        de.eventStarterParentTeacherTalk,
      ],
      [
        'Schulausflug',
        'Klassenarbeit',
        'Sporttag der Schule',
        'Elterngespräch',
      ],
    );
    expect(
      [
        ch.eventStarterSchoolTrip,
        ch.eventStarterSchoolTest,
        ch.eventStarterSportsDay,
        ch.eventStarterParentTeacherTalk,
      ],
      ['Schulreise', 'Prüfung', 'Sporttag', 'Elterngespräch'],
    );
    expect(
      [
        at.eventStarterSchoolTrip,
        at.eventStarterSchoolTest,
        at.eventStarterSportsDay,
        at.eventStarterParentTeacherTalk,
      ],
      ['Wandertag', 'Schularbeit', 'Sporttag der Schule', 'Elterngespräch'],
    );
    // What no country words differently stays the German one.
    for (final l in [ch, at]) {
      expect(l.eventStarterParentsEvening, 'Elternabend');
      expect(l.eventStarterSchoolParty, 'Schulfest');
      expect(l.eventTemplatesSchool, 'Schule');
    }
  });

  test('Swiss German says Sackgeld, never Taschengeld (specs/31)', () {
    final de = jsonDecode(File('l10n/app_de.arb').readAsStringSync()) as Map;
    final ch = lookupAppLocalizations(const Locale('de', 'CH'));
    final at = lookupAppLocalizations(const Locale('de', 'AT'));
    expect(ch.modulePocketMoneyName, 'Sackgeld');
    expect(ch.pocketMoneyMine, 'Mein Sackgeld');
    expect(at.modulePocketMoneyName, 'Taschengeld');
    expect(at.pocketMoneyWordAllowance, 'Taschengeld');
    // Every German message that says Taschengeld has its Swiss word.
    final swiss =
        jsonDecode(File('l10n/app_de_CH.arb').readAsStringSync()) as Map;
    final keys = [
      for (final MapEntry(:key, :value) in de.entries)
        if (!(key as String).startsWith('@') &&
            (value as String).contains('Taschengeld'))
          key,
    ];
    expect(keys, isNotEmpty);
    for (final key in keys) {
      final value = swiss[key] as String?;
      expect(value, isNotNull, reason: '$key needs a de_CH override');
      expect(value, isNot(contains('Taschengeld')), reason: key);
      expect(value, contains('Sackgeld'), reason: key);
    }
  });

  for (final (locale, month) in [
    (const Locale('de', 'AT'), 'Jänner 2026'),
    (const Locale('de', 'CH'), 'Januar 2026'),
    (const Locale('de'), 'Januar 2026'),
  ]) {
    testWidgets('dates in $locale say $month', (t) async {
      String? shown;
      await t.pumpWidget(
        MaterialApp(
          locale: locale,
          supportedLocales: appLocales,
          localizationsDelegates: localizationsDelegates,
          home: Builder(
            builder: (context) {
              shown = DateFormat.yMMMM(
                Localizations.localeOf(context).toLanguageTag(),
              ).format(DateTime(2026, 1, 5));
              return const SizedBox();
            },
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(shown, month);
    });
  }
}
