import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/app.dart' show localizationsDelegates;
import 'package:wuselwall/core/l10n/app_locale.dart';
import 'package:wuselwall/core/ui/amount_pad.dart';

// The number pad (specs/31): digits, the language's decimal separator and a key that
// takes the last one back; no keyboard; an amount in minor units out.

Future<void> _pump(
  WidgetTester t, {
  Locale locale = const Locale('de'),
  String currency = 'EUR',
  int max = 100000000,
  int? initial,
  String? Function(int)? check,
  required ValueChanged<int> onDone,
  double textScale = 1,
  Size size = const Size(400, 900),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      locale: locale,
      supportedLocales: appLocales,
      localizationsDelegates: localizationsDelegates,
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(
          body: AmountPad(
            currency: currency,
            title: 'Wie viel?',
            max: max,
            initial: initial,
            check: check,
            onDone: onDone,
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _type(WidgetTester t, String keys) async {
  for (final k in keys.split('')) {
    final key = k == '<'
        ? const ValueKey('amount-pad-back')
        : ValueKey('amount-pad-$k');
    await t.ensureVisible(find.byKey(key));
    await t.tap(find.byKey(key));
    await t.pump();
  }
}

Future<void> _done(WidgetTester t) async {
  await t.ensureVisible(find.byKey(const ValueKey('amount-pad-done')));
  await t.tap(find.byKey(const ValueKey('amount-pad-done')));
  await t.pump();
}

String _display(WidgetTester t) {
  final texts = t
      .widgetList<Text>(
        find.descendant(
          of: find.byKey(const ValueKey('amount-pad-display')),
          matching: find.byType(Text),
        ),
      )
      .map((w) => w.data)
      .toList();
  return texts.join(' ');
}

void main() {
  testWidgets('German: digits and a comma become cents', (t) async {
    int? done;
    await _pump(t, onDone: (v) => done = v);
    expect(find.byKey(const ValueKey('amount-pad-,')), findsOneWidget);
    expect(find.byKey(const ValueKey('amount-pad-.')), findsNothing);
    await _type(t, '12,5');
    expect(_display(t), '€ 12,5');
    await _done(t);
    expect(done, 1250);
  });

  testWidgets('Swiss German and English write a point', (t) async {
    for (final (locale, currency, symbol) in [
      (const Locale('de', 'CH'), 'CHF', 'CHF'),
      (const Locale('en'), 'GBP', '£'),
    ]) {
      int? done;
      await _pump(
        t,
        locale: locale,
        currency: currency,
        onDone: (v) => done = v,
      );
      expect(find.byKey(const ValueKey('amount-pad-.')), findsOneWidget);
      await _type(t, '3.99');
      expect(_display(t), '$symbol 3.99');
      await _done(t);
      expect(done, 399);
    }
  });

  testWidgets('no third decimal, no second comma, no leading zeros', (t) async {
    int? done;
    await _pump(t, onDone: (v) => done = v);
    await _type(t, '0012,345,');
    expect(_display(t), '€ 12,34');
    await _type(t, '<<<');
    expect(_display(t), '€ 12');
    await _type(t, ',05');
    await _done(t);
    expect(done, 1205);
  });

  testWidgets('a comma first means zero, and zero is no amount', (t) async {
    int? done;
    await _pump(t, onDone: (v) => done = v);
    await _type(t, ',');
    expect(_display(t), '€ 0,');
    await _done(t);
    expect(done, isNull, reason: 'nothing to book');
    await _type(t, '5');
    await _done(t);
    expect(done, 50);
  });

  testWidgets('nothing above the cap can be typed', (t) async {
    int? done;
    await _pump(t, max: 2000, onDone: (v) => done = v);
    await _type(t, '25');
    expect(_display(t), '€ 2', reason: 'CHF 25 is above 20');
    await _type(t, '0');
    await _done(t);
    expect(done, 2000);
  });

  testWidgets('a check refuses with its own sentence', (t) async {
    int? done;
    await _pump(
      t,
      check: (v) => v > 1000 ? 'Du hast 10 €.' : null,
      onDone: (v) => done = v,
    );
    await _type(t, '12');
    expect(find.text('Du hast 10 €.'), findsOneWidget);
    await _done(t);
    expect(done, isNull);
    await _type(t, '<');
    expect(find.text('Du hast 10 €.'), findsNothing);
    await _done(t);
    expect(done, 100);
  });

  testWidgets('starts with a given amount', (t) async {
    int? done;
    await _pump(t, initial: 4500, onDone: (v) => done = v);
    expect(_display(t), '€ 45');
    await _done(t);
    expect(done, 4500);
  });

  testWidgets('a screen reader hears the amount in words', (t) async {
    final semantics = t.ensureSemantics();
    await _pump(
      t,
      locale: const Locale('de', 'CH'),
      currency: 'CHF',
      onDone: (_) {},
    );
    expect(find.bySemanticsLabel('Noch kein Betrag'), findsOneWidget);
    await _type(t, '12.5');
    expect(find.bySemanticsLabel('12 Franken 50'), findsOneWidget);
    expect(find.bySemanticsLabel('Punkt'), findsOneWidget);
    expect(find.bySemanticsLabel('Letzte Ziffer löschen'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('fits a narrow phone with enlarged text', (t) async {
    int? done;
    await _pump(
      t,
      size: const Size(320, 640),
      textScale: 2,
      onDone: (v) => done = v,
    );
    expect(t.takeException(), isNull);
    await _type(t, '7');
    await _done(t);
    expect(done, 700);
    // Every key stays a large target.
    final key = t.getSize(find.byKey(const ValueKey('amount-pad-7')));
    expect(key.height, greaterThanOrEqualTo(56));
  });
}
