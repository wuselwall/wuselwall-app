import 'package:flutter/material.dart';

/// The label under a tile's picture, always [lines] lines tall, so the tiles of a grid
/// are one height whatever their text. A shorter label sits in the middle.
///
/// Flutter cannot hyphenate: a single long word ("Toilettenpapier") shrinks to fit
/// rather than breaking mid-word; phrases wrap.
class TileLabel extends StatelessWidget {
  const TileLabel(this.text, {required this.lines, this.style, super.key});

  final String text;
  final int lines;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      // Holds the room of [lines] lines at the current text size.
      ExcludeSemantics(
        child: Visibility(
          visible: false,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: Text('\n' * (lines - 1), maxLines: lines, style: style),
        ),
      ),
      if (text.trim().contains(' '))
        Text(
          text,
          maxLines: lines,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: style,
        )
      else
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(text, maxLines: 1, style: style),
        ),
    ],
  );
}
