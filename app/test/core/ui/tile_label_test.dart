import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/core/ui/tile_label.dart';

void main() {
  Widget app(double scale) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(scale)),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: TileLabel('Pizza', lines: 3, key: ValueKey('short')),
          ),
          SizedBox(
            width: 100,
            child: TileLabel(
              'Fischstäbchen mit Kartoffelstock und Erbsen und Rüebli',
              lines: 3,
              key: ValueKey('long'),
            ),
          ),
          SizedBox(
            width: 100,
            child: TileLabel(
              'Donaudampfschifffahrtsgesellschaft',
              lines: 3,
              key: ValueKey('word'),
            ),
          ),
        ],
      ),
    ),
  );

  for (final scale in [1.0, 2.0]) {
    testWidgets('labels are one height whatever their text (×$scale)', (
      t,
    ) async {
      await t.pumpWidget(app(scale));
      final short = t.getSize(find.byKey(const ValueKey('short'))).height;
      expect(t.getSize(find.byKey(const ValueKey('long'))).height, short);
      expect(t.getSize(find.byKey(const ValueKey('word'))).height, short);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('a single long word is not broken', (t) async {
    await t.pumpWidget(app(1));
    final word = t.widget<Text>(
      find.text('Donaudampfschifffahrtsgesellschaft'),
    );
    expect(word.maxLines, 1);
  });
}
