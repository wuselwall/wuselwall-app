import 'package:flutter/material.dart';

/// The title of a settings page's app bar, which shares the bar with the Advanced chip.
/// [title] when it fits on one line, otherwise [shortTitle] ("Aufgaben" for "Aufgaben &
/// Belohnungen") rather than a title cut mid-word (specs/21, "Where the settings live").
/// A title that nearly fits ("Benachrichtigungen" on most phones) is drawn a little smaller
/// first, down to [_smallest] of its size, so the page keeps the name its row had.
/// [subtitle] is a second, smaller line, such as the person a page belongs to.
class SettingsBarTitle extends StatelessWidget {
  const SettingsBarTitle({
    required this.title,
    this.shortTitle,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? shortTitle;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final short = shortTitle;
        final room = constraints.maxWidth;
        final width = _width(context, title);
        final fits = !room.isFinite || width <= room;
        // Nearly fitting: the whole title, a little smaller, says more than its short form.
        final shrunk = !fits && room >= width * _smallest;
        final text = short != null && short != title && !fits && !shrunk
            ? short
            : title;
        final line = shrunk
            ? FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(text, maxLines: 1),
              )
            : Text(text, maxLines: 1, overflow: TextOverflow.ellipsis);
        final subtitle = this.subtitle;
        if (subtitle == null) return line;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            line,
            Text(
              subtitle,
              key: const ValueKey('settings-bar-subtitle'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );
      },
    );
  }

  /// How far a title may shrink before its short form takes over.
  static const _smallest = 0.8;

  /// The width of [text] on one line in the bar's title style.
  static double _width(BuildContext context, String text) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: DefaultTextStyle.of(context).style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }
}
