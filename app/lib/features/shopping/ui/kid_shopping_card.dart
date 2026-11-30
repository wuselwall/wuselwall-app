import 'package:flutter/material.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/kid/ui/kid_widgets.dart';

/// The shopping list at the end of a child's day in the simple view, which has no tab
/// for it (specs/09 "The simple view"): one card that opens the list.
class KidShoppingCard extends StatelessWidget {
  const KidShoppingCard({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: l10n.kidTabShopping,
      excludeSemantics: true,
      child: KidCard(
        key: const ValueKey('kid-simple-shopping'),
        onTap: onTap,
        child: Row(
          children: [
            const Icon(Icons.shopping_basket_rounded, size: 40),
            const SizedBox(width: Tokens.space3),
            Expanded(
              child: Text(
                l10n.kidTabShopping,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 32),
          ],
        ),
      ),
    );
  }
}
