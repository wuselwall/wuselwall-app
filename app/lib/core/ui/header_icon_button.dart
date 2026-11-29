import 'package:flutter/material.dart';

/// A header's own action (search, settings) on a disc of the surface colour, in full
/// ink: a header is a sky or a module's band, and a bare icon gets lost on both, most
/// of all in the dark (specs/17 "Header actions").
class HeaderIconButton extends StatelessWidget {
  const HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.wall = false,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  /// The wall's size: a 56 target, read from across the room.
  final bool wall;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final disc = wall ? 48.0 : 40.0;
    return IconButton(
      tooltip: tooltip,
      // The whole target takes the tap; the disc is only what is drawn. Off the wall
      // the register's theme sets the target (48, for children 56).
      constraints: wall
          ? const BoxConstraints.tightFor(width: 56, height: 56)
          : null,
      padding: EdgeInsets.zero,
      onPressed: onPressed,
      icon: Container(
        width: disc,
        height: disc,
        decoration: BoxDecoration(
          // The same nearly opaque surface as the wall's next-up pill.
          color: scheme.surfaceContainerLow.withValues(alpha: 0.92),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: wall ? 30 : 24, color: scheme.onSurface),
      ),
    );
  }
}
