import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/core/text/search.dart';
import 'package:wuselwall/core/ui/search_field.dart';
import 'package:wuselwall/features/meals/application/meals_providers.dart';
import 'package:wuselwall/features/meals/domain/meal_models.dart';
import 'package:wuselwall/features/search/application/search_slots.dart';

/// The recipes in the search (FR-10.3), found by their title and their tags. A tap opens
/// the recipe.
final SearchSource recipesSearchSource = SearchSource(
  id: 'recipes',
  title: (l10n) => l10n.mealsRecipesTitle,
  find: (ref, query) => [
    for (final r in searchIn(
      query,
      ref.watch(recipesProvider).value ?? const <Recipe>[],
      (r) => [r.title, ...r.tags],
    ))
      _RecipeTile(recipe: r),
  ],
);

class _RecipeTile extends StatelessWidget {
  const _RecipeTile({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) => ListTile(
    key: ValueKey('search-recipe-${recipe.id}'),
    leading: const SearchLeading(child: Icon(Icons.menu_book)),
    title: Text(recipe.title),
    subtitle: recipe.tags.isEmpty ? null : Text(recipe.tags.join(', ')),
    onTap: () => context.push(Routes.recipeView, extra: recipe),
  );
}
