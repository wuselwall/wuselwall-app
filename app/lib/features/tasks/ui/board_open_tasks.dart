import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/board/ui/board_detail.dart';
import 'package:wuselwall/features/board/ui/board_format.dart';
import 'package:wuselwall/features/board/ui/board_grid.dart';
import 'package:wuselwall/features/board/ui/board_primitives.dart';
import 'package:wuselwall/features/tasks/ui/task_board_detail.dart';

/// The open chores in the wall's footer: "Heute offen: Emma 2 · Paul 1", or a tick when
/// nothing is open. A tap opens the family's chore board, where they are ticked.
class BoardOpenTasksTile extends StatelessWidget {
  const BoardOpenTasksTile({required this.board, super.key});

  /// The open chores' widest: about four members on one line on the 1280 canvas,
  /// and room left for the other tiles at 200 % text.
  static const _maxWidth = 480.0;

  final WeekBoard board;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // The open chores at their own width, on one line while they fit [_maxWidth];
    // the countdowns beside them give way first.
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _maxWidth),
      child: BoardTap(
        label: l10n.boardOpenToday,
        onTap: () => unawaited(
          showBoardDetail(
            context,
            title: l10n.boardOpenToday,
            body: const TaskBoardDetailBody(),
          ),
        ),
        child: Align(widthFactor: 1, child: _OpenTasks(board: board)),
      ),
    );
  }
}

/// "Heute offen: Emma 2 · Paul 1", or a tick when nothing is open.
class _OpenTasks extends StatelessWidget {
  const _OpenTasks({required this.board});

  final WeekBoard board;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ww = context.ww;
    final ink = Theme.of(context).colorScheme.onSurface;
    final open = [
      for (final m in board.members)
        if ((board.openTasks[m.id] ?? 0) > 0) (m, board.openTasks[m.id]!),
    ];

    if (MediaQuery.textScalerOf(context).scale(24) > 32) {
      return Text(
        open.isEmpty
            ? l10n.boardAllDone
            : '${l10n.boardOpenToday}: ${open.map((e) => '${context.memberName(board, e.$1)} ${e.$2}').join(' · ')}',
        style: boardUi(24, color: ink),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    if (open.isEmpty) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle, size: 30, color: ww.success),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              l10n.boardAllDone,
              style: boardUi(26, weight: FontWeight.w600, color: ink),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
            ),
          ),
        ],
      );
    }

    final label = Text(
      l10n.boardOpenToday,
      style: boardUi(26, weight: FontWeight.w600, color: ww.ink2),
      maxLines: 1,
      softWrap: false,
    );
    Widget chip(BoardMember m, int count) {
      final name = Text(
        context.memberName(board, m),
        style: boardUi(26, weight: FontWeight.w600, color: ink),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        softWrap: false,
      );
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          MemberDot(
            memberColor: m.color,
            semanticLabel: context.memberName(board, m),
            size: 14,
          ),
          const SizedBox(width: 6),
          Flexible(child: name),
          const SizedBox(width: 4),
          Text(
            '$count',
            style: boardNum(26, weight: FontWeight.w700, color: ink),
            maxLines: 1,
            softWrap: false,
          ),
        ],
      );
    }

    // The gaps are the chips' own padding, not the Wrap's spacing: a Wrap's
    // intrinsic width leaves its spacing out, so the footer's IntrinsicHeight would
    // size the bar for a second line that is never drawn.
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        label,
        for (final (m, count) in open)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 20),
            child: chip(m, count),
          ),
      ],
    );
  }
}
