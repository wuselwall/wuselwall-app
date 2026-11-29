import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/rituals/domain/countdown.dart';
import 'package:wuselwall/features/rituals/ui/countdown_widgets.dart';

void main() {
  final today = DateTime(2026, 10, 24);
  final de = lookupAppLocalizations(const Locale('de'));

  Countdown inDays(int days, {CountdownKind kind = CountdownKind.event}) =>
      Countdown(
        kind: kind,
        date: DateTime(today.year, today.month, today.day + days),
        title: 'Zoo',
      );

  group('countdownWhen (specs/27 "How it counts")', () {
    test('children and the wall count nights up to a week', () {
      expect(countdownWhen(de, inDays(2), today), 'noch 2× schlafen');
      expect(countdownWhen(de, inDays(7), today), 'noch 7× schlafen');
    });

    test('beyond a week they count days', () {
      expect(countdownWhen(de, inDays(8), today), 'noch 8 Tage');
      expect(countdownWhen(de, inDays(30), today), 'noch 30 Tage');
    });

    test('grown-ups always read "in N Tagen"', () {
      expect(countdownWhen(de, inDays(2), today, sleeps: false), 'in 2 Tagen');
      expect(countdownWhen(de, inDays(9), today, sleeps: false), 'in 9 Tagen');
    });

    test(
      'the day before is "Morgen!", the day itself "Heute!", for everyone',
      () {
        for (final sleeps in [true, false]) {
          expect(
            countdownWhen(de, inDays(1), today, sleeps: sleeps),
            'Morgen!',
          );
          expect(countdownWhen(de, inDays(0), today, sleeps: sleeps), 'Heute!');
        }
      },
    );
  });

  group('countdownTitle of a birthday', () {
    Countdown birthday({int? age}) => Countdown(
      kind: CountdownKind.birthday,
      date: DateTime(2026, 10, 27),
      title: 'Paul',
      age: age,
    );

    test('says the age the member turns, in all four languages', () {
      final expected = {
        'de': 'Paul wird 8',
        'en': 'Paul turns 8',
        'fr': 'Les 8 ans de Paul',
        'es': 'Paul cumple 8 años',
      };
      for (final MapEntry(key: lang, value: text) in expected.entries) {
        expect(
          countdownTitle(
            lookupAppLocalizations(Locale(lang)),
            birthday(age: 8),
          ),
          text,
          reason: lang,
        );
      }
    });

    test('one year old reads naturally', () {
      expect(
        countdownTitle(
          lookupAppLocalizations(const Locale('es')),
          birthday(age: 1),
        ),
        'Paul cumple 1 año',
      );
      expect(
        countdownTitle(
          lookupAppLocalizations(const Locale('fr')),
          birthday(age: 1),
        ),
        'Le premier anniversaire de Paul',
      );
    });

    test('without an age, whose birthday it is', () {
      expect(countdownTitle(de, birthday()), 'Geburtstag von Paul');
    });

    group('read by the birthday child (issue #319)', () {
      Countdown own({int? age}) => Countdown(
        kind: CountdownKind.birthday,
        date: DateTime(2026, 10, 27),
        title: 'Paul',
        memberId: 'p-paul',
        age: age,
      );

      test('before the day it is theirs, in all four languages', () {
        final expected = {
          'de': ('Du wirst 8', 'Dein Geburtstag'),
          'en': ('You turn 8', 'Your birthday'),
          'fr': ('Tu vas avoir 8 ans', 'Ton anniversaire'),
          'es': ('Cumples 8 años', 'Tu cumpleaños'),
        };
        for (final MapEntry(key: lang, value: text) in expected.entries) {
          final l10n = lookupAppLocalizations(Locale(lang));
          expect(
            countdownTitle(l10n, own(age: 8), viewer: 'p-paul', today: today),
            text.$1,
            reason: lang,
          );
          expect(
            countdownTitle(l10n, own(), viewer: 'p-paul', today: today),
            text.$2,
            reason: lang,
          );
        }
      });

      test('on the day it says so, without their name', () {
        final day = DateTime(2026, 10, 27);
        final expected = {
          'de': 'DU hast Geburtstag!',
          'en': "It's YOUR birthday!",
          'fr': 'C’est TON anniversaire !',
          'es': '¡Es TU cumpleaños!',
        };
        for (final MapEntry(key: lang, value: text) in expected.entries) {
          expect(
            countdownTitle(
              lookupAppLocalizations(Locale(lang)),
              own(age: 8),
              viewer: 'p-paul',
              today: day,
            ),
            text,
            reason: lang,
          );
        }
      });

      test('a sibling still reads the name', () {
        expect(
          countdownTitle(de, own(age: 8), viewer: 'p-emma', today: today),
          'Paul wird 8',
        );
      });
    });
  });
}
