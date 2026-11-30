import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/core/money/money.dart';
import 'package:wuselwall/l10n/generated/app_localizations.dart';

// Money as text (specs/31): whole minor units in, the screen's writing out, and back.

const _nb = ' ';
const _nnb = ' ';

void main() {
  group('formatMoney', () {
    // amount 12.50, minus 3.50, a whole 12 and 1 234.56, per language and currency.
    const expected = <String, Map<String, List<String>>>{
      'de': {
        'CHF': [
          '12,50${_nb}CHF',
          '-3,50${_nb}CHF',
          '12${_nb}CHF',
          '1.234,56${_nb}CHF',
        ],
        'EUR': ['12,50$_nb€', '-3,50$_nb€', '12$_nb€', '1.234,56$_nb€'],
        'GBP': ['12,50$_nb£', '-3,50$_nb£', '12$_nb£', '1.234,56$_nb£'],
        'USD': ['12,50$_nb\$', '-3,50$_nb\$', '12$_nb\$', '1.234,56$_nb\$'],
      },
      'de-CH': {
        'CHF': [
          'CHF${_nb}12.50',
          '-CHF${_nb}3.50',
          'CHF${_nb}12',
          "CHF${_nb}1'234.56",
        ],
        'EUR': ['€${_nb}12.50', '-€${_nb}3.50', '€${_nb}12', "€${_nb}1'234.56"],
        'GBP': ['£${_nb}12.50', '-£${_nb}3.50', '£${_nb}12', "£${_nb}1'234.56"],
        'USD': [
          '\$${_nb}12.50',
          '-\$${_nb}3.50',
          '\$${_nb}12',
          "\$${_nb}1'234.56",
        ],
      },
      'en': {
        'CHF': ['CHF12.50', '-CHF3.50', 'CHF12', 'CHF1,234.56'],
        'EUR': ['€12.50', '-€3.50', '€12', '€1,234.56'],
        'GBP': ['£12.50', '-£3.50', '£12', '£1,234.56'],
        'USD': ['\$12.50', '-\$3.50', '\$12', '\$1,234.56'],
      },
      'fr': {
        'CHF': [
          '12,50${_nb}CHF',
          '-3,50${_nb}CHF',
          '12${_nb}CHF',
          '1${_nnb}234,56${_nb}CHF',
        ],
        'EUR': ['12,50$_nb€', '-3,50$_nb€', '12$_nb€', '1${_nnb}234,56$_nb€'],
        'GBP': ['12,50$_nb£', '-3,50$_nb£', '12$_nb£', '1${_nnb}234,56$_nb£'],
        'USD': [
          '12,50$_nb\$',
          '-3,50$_nb\$',
          '12$_nb\$',
          '1${_nnb}234,56$_nb\$',
        ],
      },
      'es': {
        'CHF': [
          '12,50${_nb}CHF',
          '-3,50${_nb}CHF',
          '12${_nb}CHF',
          '1.234,56${_nb}CHF',
        ],
        'EUR': ['12,50$_nb€', '-3,50$_nb€', '12$_nb€', '1.234,56$_nb€'],
        'GBP': ['12,50$_nb£', '-3,50$_nb£', '12$_nb£', '1.234,56$_nb£'],
        'USD': ['12,50$_nb\$', '-3,50$_nb\$', '12$_nb\$', '1.234,56$_nb\$'],
      },
    };
    for (final MapEntry(key: locale, value: byCurrency) in expected.entries) {
      for (final MapEntry(key: currency, value: texts) in byCurrency.entries) {
        test('$currency in $locale', () {
          String f(int minor) =>
              formatMoney(minor, currency: currency, locale: locale);
          expect([f(1250), f(-350), f(1200), f(123456)], texts);
        });
      }
    }

    test('a whole amount keeps its decimals when asked', () {
      expect(
        formatMoney(1200, currency: 'EUR', locale: 'de', alwaysDecimals: true),
        '12,00$_nb€',
      );
    });

    test('a negative balance carries its minus in front in every language', () {
      for (final locale in ['de', 'de-CH', 'en', 'fr', 'es']) {
        expect(
          formatMoney(-5, currency: 'CHF', locale: locale),
          startsWith('-'),
          reason: locale,
        );
      }
    });

    test('the largest amount the server takes prints exactly', () {
      expect(
        formatMoney(moneyMaxMinor, currency: 'EUR', locale: 'de'),
        '1.000.000$_nb€',
      );
      expect(
        formatMoney(moneyMaxMinor - 1, currency: 'EUR', locale: 'de'),
        '999.999,99$_nb€',
      );
    });
  });

  group('round trips', () {
    const locales = ['de', 'de-AT', 'de-CH', 'en', 'fr', 'es'];
    const amounts = [1, 5, 50, 99, 100, 1205, 1250, 123456, moneyMaxMinor];

    test('a negative amount is the positive one with a minus in front', () {
      for (final locale in locales) {
        for (final currency in moneyCurrencies) {
          for (final minor in amounts) {
            for (final always in [false, true]) {
              String f(int m) => formatMoney(
                m,
                currency: currency,
                locale: locale,
                alwaysDecimals: always,
              );
              expect(f(-minor), '-${f(minor)}', reason: '$locale $currency');
            }
          }
        }
      }
    });

    test('what the pad shows reads back, in every language and currency', () {
      for (final locale in locales) {
        for (final currency in moneyCurrencies) {
          for (final minor in [0, ...amounts]) {
            final text = moneyInputText(
              minor,
              currency: currency,
              locale: locale,
            );
            expect(
              parseMoney(text, currency: currency, locale: locale),
              minor,
              reason: '$locale $currency "$text"',
            );
            // The pad takes magnitudes; a debit's sign comes from its reason.
            expect(
              moneyInputText(-minor, currency: currency, locale: locale),
              text,
            );
          }
        }
      }
    });

    test('the formatted decimals are the minor units, digit for digit', () {
      for (final locale in locales) {
        for (final currency in moneyCurrencies) {
          for (final minor in amounts) {
            final text = formatMoney(
              minor,
              currency: currency,
              locale: locale,
              alwaysDecimals: true,
            );
            final separator = moneyDecimalSeparator(locale);
            final cents = (minor % 100).toString().padLeft(2, '0');
            expect(text, contains('$separator$cents'), reason: text);
          }
        }
      }
    });

    test('a balance far above one amount still prints exactly', () {
      expect(
        formatMoney(123456789012345, currency: 'EUR', locale: 'de'),
        '1.234.567.890.123,45$_nb€',
      );
      expect(
        formatMoney(-900719925474099, currency: 'CHF', locale: 'de-CH'),
        "-CHF${_nb}9'007'199'254'740.99",
      );
    });
  });

  group('parseMoney', () {
    int? de(String s) => parseMoney(s, currency: 'EUR', locale: 'de');
    int? ch(String s) => parseMoney(s, currency: 'CHF', locale: 'de-CH');

    test('takes the decimal separator of the language', () {
      expect(de('12,5'), 1250);
      expect(de('12,50'), 1250);
      expect(de('12'), 1200);
      expect(de(',5'), 50);
      expect(de('12,'), 1200);
      expect(de('0,05'), 5);
      expect(ch('12.5'), 1250);
      expect(parseMoney('3.99', currency: 'GBP', locale: 'en'), 399);
      expect(parseMoney('3,99', currency: 'USD', locale: 'fr'), 399);
      expect(parseMoney('3,99', currency: 'EUR', locale: 'es'), 399);
    });

    test('refuses what is no amount', () {
      expect(de(''), isNull);
      expect(de(','), isNull);
      expect(de('12.5'), isNull, reason: 'the other separator');
      expect(ch('12,5'), isNull, reason: 'the other separator');
      expect(de('1,2,3'), isNull);
      expect(de('12,555'), isNull, reason: 'more decimals than cents');
      expect(de('-3'), isNull);
      expect(de('1e3'), isNull);
      expect(de('1000001'), isNull, reason: 'above the cap');
      expect(de('9999999999'), isNull);
    });

    test('reads back what the pad shows', () {
      for (final minor in [1, 50, 1200, 1250, 99999]) {
        final text = moneyInputText(minor, currency: 'EUR', locale: 'de');
        expect(de(text), minor, reason: text);
        final swiss = moneyInputText(minor, currency: 'CHF', locale: 'de-CH');
        expect(ch(swiss), minor, reason: swiss);
      }
      expect(moneyInputText(1250, currency: 'EUR', locale: 'de'), '12,50');
      expect(moneyInputText(1200, currency: 'EUR', locale: 'de'), '12');
      expect(moneyInputText(1205, currency: 'CHF', locale: 'de-CH'), '12.05');
    });
  });

  group('spokenMoney', () {
    test('a screen reader hears words, never a symbol', () {
      final de = lookupAppLocalizations(const Locale('de'));
      final ch = lookupAppLocalizations(const Locale('de', 'CH'));
      final en = lookupAppLocalizations(const Locale('en'));
      final fr = lookupAppLocalizations(const Locale('fr'));
      final es = lookupAppLocalizations(const Locale('es'));
      expect(spokenMoney(ch, 1250, 'CHF'), '12 Franken 50');
      expect(spokenMoney(de, 100, 'EUR'), '1 Euro');
      expect(spokenMoney(de, -350, 'EUR'), 'minus 3 Euro 50');
      expect(spokenMoney(en, 1250, 'GBP'), '12 pounds 50');
      expect(spokenMoney(en, 100, 'USD'), '1 dollar');
      expect(spokenMoney(fr, 200, 'CHF'), '2 francs');
      expect(spokenMoney(es, 1205, 'USD'), '12 dólares 5');
      for (final l in [de, ch, en, fr, es]) {
        for (final c in moneyCurrencies) {
          final said = spokenMoney(l, 1234, c);
          expect(said, isNot(contains(c)), reason: '${l.localeName} $c');
          expect(said, isNot(matches(r'[€£$.,]')), reason: said);
        }
      }
    });
  });
}
