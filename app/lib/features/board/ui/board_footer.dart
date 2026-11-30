import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/board/application/board_slots.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/board/ui/board_grid.dart';

/// The bottom line: what the modules put there ([boardFooterSlot]: the open chores, the
/// countdowns, the shopping list) and the night indicator. The bar keeps its places:
/// the start entries at their own width, the middle in the room left, the night sign,
/// then the end entries, which give way first.
///
/// When no entry has anything to show and it is not night, there is no bar at all: the
/// footer takes no height and the week above it gets the room (specs/09 "The footer").
/// At night the bar stays, for the night sign.
class BoardFooter extends ConsumerWidget {
  const BoardFooter({required this.board, required this.night, super.key});

  static const height = 56.0;

  /// The space between two tiles of the bar.
  static const _gap = 16.0;

  final WeekBoard board;
  final bool night;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final ww = context.ww;
    // Each entry built once; one that has nothing to show leaves nothing.
    final shown = [
      for (final entry in ref.slot(boardFooterSlot))
        if (entry.build(context, ref, board) case final widget?)
          (place: entry.place, widget: widget),
    ];
    // Nothing to show and no night sign: no bar, and no height taken.
    if (shown.isEmpty && !night) return const SizedBox.shrink();
    List<Widget> at(BoardFooterPlace place) => [
      for (final entry in shown)
        if (entry.place == place) entry.widget,
    ];
    final middle = at(BoardFooterPlace.middle);

    return Container(
      constraints: BoxConstraints(minHeight: height),
      // No vertical padding: the 56 px row is the bar. Twelve pixels more here are
      // what a 16:9 panel's 720-high canvas lacks for the three day-part rows of
      // the appointments (week_board_view.dart).
      // The hairline on top is drawn over the bar, not added to its height.
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: ww.sunken,
      foregroundDecoration: BoxDecoration(
        border: Border(top: BorderSide(color: ww.line)),
      ),
      // A6: without a floor here the row (and therefore each BoardTap's actual
      // hit area) could land under 56 px tall — a nominal 56 button that is not
      // actually 56 (specs/17, t_da411148). ConstrainedBox gives IntrinsicHeight
      // a real minimum to stretch every tappable child to.
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: height),
        child: IntrinsicHeight(
          child: Row(
            // Stretched so every item's tap target is the bar's full height, not
            // just its text's — the bar itself grows past `height` at larger text
            // scales (specs/09: preserve system text scaling, never clip or
            // overflow). IntrinsicHeight gives the Row a finite height to stretch
            // to, instead of the unbounded height its loose Column slot allows.
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The start entries at their own width (the open chores, Sunday's
              // look-back), each with a gap after it, so their texts never run into
              // what follows.
              for (final entry in at(BoardFooterPlace.start)) ...[
                entry,
                const SizedBox(width: _gap),
              ],
              // The middle (the countdowns) gives way first; it keeps its room while
              // it has nothing to show, so the end stays at the end.
              Expanded(
                flex: 2,
                child: switch (middle) {
                  [] => const SizedBox.shrink(),
                  [final only] => Center(child: only),
                  // Several share the room, so none of them overflows it.
                  _ => Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final entry in middle) Flexible(child: entry),
                      ],
                    ),
                  ),
                },
              ),
              const SizedBox(width: _gap),
              if (night) ...[
                Icon(Icons.nightlight_round, size: 28, color: ww.ink3),
                const SizedBox(width: 8),
                // Flexible, not a fixed child: at large text scales with a long
                // locale string ("Nachtmodus") this label gives way to the
                // end entries rather than forcing a RenderFlex overflow
                // (specs/09: truncate content, not font size).
                Flexible(
                  child: Text(
                    l10n.boardNightMode,
                    style: boardUi(24, weight: FontWeight.w600, color: ww.ink3),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    softWrap: false,
                  ),
                ),
                const SizedBox(width: 16),
              ],
              // Flexible: an end entry's own label and count truncate before the
              // Row overflows at larger text scales (specs/09).
              for (final entry in at(BoardFooterPlace.end))
                Flexible(child: entry),
            ],
          ),
        ),
      ),
    );
  }
}
