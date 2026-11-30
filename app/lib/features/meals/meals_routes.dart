import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/features/meals/domain/meal_models.dart';
import 'package:wuselwall/features/meals/ui/recipe_editor_page.dart';
import 'package:wuselwall/features/meals/ui/recipe_view_page.dart';
import 'package:wuselwall/features/meals/ui/recipes_page.dart';

/// The pages of Essen (ADR-024): the router has them only while the module is on.
final List<RouteBase> mealsRoutes = [
  materialRoute(path: Routes.recipes, builder: (_, _) => const RecipesPage()),
  materialRoute(
    path: Routes.recipeEdit,
    builder: (_, state) => RecipeEditorPage(recipe: state.extra as Recipe?),
  ),
  materialRoute(
    path: Routes.recipeView,
    builder: (_, state) => RecipeViewPage(initial: state.extra! as Recipe),
  ),
];
