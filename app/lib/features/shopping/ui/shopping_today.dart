import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/home/application/home_tab.dart';
import 'package:wuselwall/features/kid/application/child_view.dart';
import 'package:wuselwall/features/shopping/application/shopping_providers.dart';
import 'package:wuselwall/features/shopping/application/shopping_sync.dart';
import 'package:wuselwall/features/shopping/ui/shopping_start_host.dart';
import 'package:wuselwall/features/today/application/today_slots.dart';
import 'package:wuselwall/features/today/domain/notice.dart';

/// Open items on the household's default shopping list (the list the wall writes to).
final defaultShoppingOpenProvider = Provider<int>((ref) {
  final lists = ref.watch(shoppingListsProvider).value ?? const [];
  return lists.where((l) => l.isDefault).firstOrNull?.openCount ?? 0;
});

/// The open items of the default list, under the adult Today agenda. Nothing about the
/// list where it is switched off for whoever is here.
TodayBlock? shoppingTodayBlock(Ref ref) {
  if (!ref.watch(shoppingOfferedProvider)) return null;
  final open = ref.watch(defaultShoppingOpenProvider);
  if (open == 0) return null;
  return TodayBlock(
    title: (l10n) => l10n.todayShoppingTitle,
    rows: [TodayShoppingRow(open: open)],
  );
}

/// What a pull on Today does for the list: one sync with the server.
Future<void> refreshShoppingToday(ProviderContainer container) =>
    container.read(shoppingSyncProvider.notifier).sync();

/// "Sabine kauft gerade ein (Baumarkt)": another adult's running trip, with a link to its
/// list (specs/07 "Telling the others").
TodayNoticeLook shoppingNoticeLook(
  BuildContext context,
  WidgetRef ref,
  AppNotice notice,
) => (
  icon: Icons.shopping_cart_outlined,
  text: context.l10n.todayNoticeShopping(notice.name, notice.listName ?? ''),
  linkLabel: context.l10n.todayNoticeShoppingList,
  onLink: () => openShoppingList(ref, notice.listId),
);

/// "3 Sachen offen" on the adult Today tab; a tap opens the shopping tab.
class TodayShoppingRow extends ConsumerWidget {
  const TodayShoppingRow({required this.open, super.key});

  final int open;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
    leading: const Icon(Icons.shopping_cart_outlined),
    title: Text(context.l10n.todayShoppingOpen(open)),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => ref.read(homeTabProvider.notifier).select(HomeTab.shopping),
  );
}
