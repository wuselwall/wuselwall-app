import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/core/ui/header_icon_button.dart';

void main() {
  Future<void> pump(
    WidgetTester t, {
    required bool wall,
    VoidCallback? onTap,
  }) => t.pumpWidget(
    MaterialApp(
      theme: ThemeData.dark(),
      home: Scaffold(
        body: Center(
          child: HeaderIconButton(
            wall: wall,
            icon: Icons.settings,
            tooltip: 'Settings',
            onPressed: onTap ?? () {},
          ),
        ),
      ),
    ),
  );

  for (final (wall, target, disc) in [
    (false, 48.0, 40.0),
    (true, 56.0, 48.0),
  ]) {
    testWidgets('a ${wall ? 'wall' : 'bar'} action is an ink icon on a surface '
        'disc inside its whole tap target', (t) async {
      var taps = 0;
      await pump(t, wall: wall, onTap: () => taps++);
      final scheme = Theme.of(t.element(find.byType(HeaderIconButton)))
          .colorScheme;

      expect(t.getSize(find.byType(IconButton)), Size.square(target));
      final box = find.descendant(
        of: find.byType(IconButton),
        matching: find.byType(Container),
      );
      expect(t.getSize(box), Size.square(disc));
      final decoration = t.widget<Container>(box).decoration! as BoxDecoration;
      expect(decoration.shape, BoxShape.circle);
      expect(decoration.color!.a, closeTo(0.92, 0.001));
      expect(t.widget<Icon>(find.byType(Icon)).color, scheme.onSurface);

      // The corner of the target, outside the disc, still takes the tap.
      await t.tapAt(t.getTopLeft(find.byType(IconButton)) + const Offset(2, 2));
      expect(taps, 1);
      expect(find.byTooltip('Settings'), findsOneWidget);
    });
  }
}
