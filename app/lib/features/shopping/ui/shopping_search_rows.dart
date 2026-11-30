import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/text/search.dart';
import 'package:wuselwall/core/ui/search_field.dart';
import 'package:wuselwall/features/home/application/home_tab.dart';
import 'package:wuselwall/features/search/application/search_slots.dart';
import 'package:wuselwall/features/shopping/application/shopping_providers.dart';
import 'package:wuselwall/features/shopping/domain/shopping_item.dart';

/// The open items of the shopping lists in the search (FR-10.3), each with the list it
/// is on. A tap shows that list.
final SearchSource shoppingSearchSource = SearchSource(
  id: 'shopping',
  title: (l10n) => l10n.shoppingTitle,
  find: (ref, query) {
    final lists = {
      for (final list
          in ref.watch(shoppingListsProvider).value ?? const <ShoppingList>[])
        list.id: list,
    };
    return [
      for (final i in searchIn(query, [
        for (final item
            in ref.watch(shoppingItemsProvider).value ?? const <ShoppingItem>[])
          if (!item.checked) item,
      ], (i) => [i.name]))
        _ItemTile(item: i, list: lists[i.listId]),
    ];
  },
);

/// An open item of a shopping list. A tap shows the list it is on.
class _ItemTile extends ConsumerWidget {
  const _ItemTile({required this.item, required this.list});

  final ShoppingItem item;
  final ShoppingList? list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quantity = item.quantity;
    return ListTile(
      key: ValueKey('search-item-${item.id}'),
      leading: const SearchLeading(child: Icon(Icons.shopping_basket_outlined)),
      title: Text(
        quantity == null || quantity.trim().isEmpty
            ? item.name
            : '${item.name} · $quantity',
      ),
      subtitle: list == null ? null : Text(list!.name),
      onTap: () {
        if (item.listId case final id?) {
          ref.read(selectedListIdProvider.notifier).select(id);
        }
        leaveSearchFor(context, ref, HomeTab.shopping);
      },
    );
  }
}
