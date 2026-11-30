import 'package:flutter/widgets.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/kid/application/child_view.dart';
import 'package:wuselwall/features/kid/application/kid_providers.dart';
import 'package:wuselwall/features/kid/application/kid_slots.dart';
import 'package:wuselwall/features/shopping/ui/kid_shopping_card.dart';
import 'package:wuselwall/features/shopping/ui/shopping_page.dart';

/// What this module adds to the `kid` shell's slots (ADR-024): who is offered the
/// shopping list, its tab of the kid home, and its card and page in the simple view.
final List<Contribution<Object?>> shoppingKidContributions = [
  // An adult always; a child, and a shared device with nobody chosen, only where the
  // family switched it on (`household.kid_shopping`, specs/09 "What a child sees").
  shoppingOfferSlot.add(
    (ref) =>
        ref.watch(viewerProvider) == Viewer.adult ||
        ref.watch(childSwitchProvider(kidShoppingKey)),
  ),
  // The kid home's tab follows the family's switch for children whoever holds the
  // device. A server older than the switch has no row and keeps the tab; so does a
  // device that cannot read the settings, as a child only adds and ticks there.
  kidTabSlot.add((
    tab: KidTab.shopping,
    offered: (ref) => ref.watch(childSwitchProvider(kidShoppingKey)),
    build: (_) => const ShoppingBody(),
  )),
  kidSimplePageSlot.add((
    tab: KidTab.shopping,
    offered: (ref) => ref.watch(shoppingOfferedProvider),
    build: (_) => const ShoppingBody(),
  )),
  kidSimpleEndSlot.add(
    (context, ref, day) => [
      if (ref.watch(shoppingOfferedProvider)) ...[
        const SizedBox(height: Tokens.space6),
        KidShoppingCard(onTap: () => day.open(KidTab.shopping)),
      ],
    ],
  ),
];
