import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/board/ui/board_detail.dart';
import 'package:wuselwall/features/board/ui/board_grid.dart';
import 'package:wuselwall/features/identity/ui/acting_profile_bar.dart';
import 'package:wuselwall/features/kid/application/child_view.dart';
import 'package:wuselwall/features/shopping/ui/shopping_page.dart';

/// The shopping list at the end of the wall's footer: its name and how many things are
/// on it. A tap opens the list on the wall.
class BoardShoppingTile extends StatelessWidget {
  const BoardShoppingTile({required this.board, super.key});

  final WeekBoard board;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return BoardTap(
      label: l10n.boardShoppingList,
      onTap: () => unawaited(
        showBoardDetail(
          context,
          title: l10n.boardShoppingList,
          body: const WallShopping(),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.shopping_basket_outlined,
            size: 32,
            color: scheme.onSurface,
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              l10n.boardShoppingList,
              style: boardUi(
                26,
                weight: FontWeight.w600,
                color: scheme.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${board.shoppingCount}',
            style: boardNum(
              26,
              weight: FontWeight.w800,
              color: scheme.onSurface,
            ),
            maxLines: 1,
            softWrap: false,
          ),
        ],
      ),
    );
  }
}

/// The wall's shopping list, with the avatars under it: the wall writes as whoever
/// tapped their name. Where the family keeps the list from the children
/// (`household.kid_shopping` off) it opens only once an adult has done so; until
/// then, and for a child, it says who it is for (specs/09 "What a child sees").
class WallShopping extends ConsumerWidget {
  const WallShopping({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A child under twelve who taps their name here gets their simple view, which has
    // the list where the family offers it (the detail closes itself, board_detail.dart).
    // The bar floats over the list, as on every page with it (#311).
    return WithActingProfileBar(
      child: ref.watch(shoppingOfferedProvider)
          ? const ShoppingBody()
          : Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  context.l10n.boardShoppingAskAdult,
                  key: const ValueKey('wall-shopping-adults'),
                  style: boardUi(
                    28,
                    weight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
    );
  }
}
