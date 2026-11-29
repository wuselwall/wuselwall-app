import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/text/fold.dart';
import 'package:wuselwall/core/ui/emoji_picture.dart';
import 'package:wuselwall/core/ui/ringed_avatar.dart';
import 'package:wuselwall/core/ui/snackbars.dart';
import 'package:wuselwall/core/ui/time_wheel.dart';
import 'package:wuselwall/features/board/ui/board_format.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/meals/application/meal_undo.dart';
import 'package:wuselwall/features/meals/application/meals_providers.dart';
import 'package:wuselwall/features/meals/data/meals_repository.dart';
import 'package:wuselwall/features/meals/data/starter_meals.dart';
import 'package:wuselwall/features/meals/domain/meal_ideas.dart';
import 'package:wuselwall/features/meals/domain/meal_models.dart';
import 'package:wuselwall/features/meals/domain/meal_suggestions.dart';
import 'package:wuselwall/features/meals/ui/count_stepper.dart';
import 'package:wuselwall/features/meals/ui/meals_format.dart';
import 'package:wuselwall/features/rituals/domain/meal_icons.dart';
import 'package:wuselwall/features/settings/application/app_locale_provider.dart';
import 'package:wuselwall/features/shopping/application/starter_providers.dart';

/// Opens the editor for one slot of one day. Everything except the dish saves on its
/// own, as it changes; the dish and the rest of the fields save with the button.
Future<void> showMealEditor(
  BuildContext context, {
  required DateTime date,
  required PlanSlot slot,
  MealEntry? entry,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => _MealEditorSheet(date: date, slot: slot, entry: entry),
);

/// The three answers to "is this person eating": by the rule, or set by hand.
enum _Eating { automatic, yes, no }

class _MealEditorSheet extends ConsumerStatefulWidget {
  const _MealEditorSheet({
    required this.date,
    required this.slot,
    required this.entry,
  });

  final DateTime date;
  final PlanSlot slot;
  final MealEntry? entry;

  @override
  ConsumerState<_MealEditorSheet> createState() => _MealEditorSheetState();
}

class _MealEditorSheetState extends ConsumerState<_MealEditorSheet> {
  late final TextEditingController _text;
  String? _recipeId;
  int? _servings;
  String? _cook;
  TimeOfDay? _time;
  late int _guests;
  late Map<String, bool> _overrides;
  bool _busy = false;

  /// Which six of the country's dishes are shown; "other ideas" turns the page.
  int _ideasPage = 0;

  /// What the ideas are narrowed to; null shows every dish.
  DishFilter? _dishFilter;

  /// The idea the title was filled from, while the title still is its name: its
  /// ingredients are shown and can be taken over as a recipe.
  StarterDish? _pickedDish;

  /// Whether saving [_pickedDish] also makes it one of the family's recipes.
  bool _asRecipe = true;

  @override
  void initState() {
    super.initState();
    final e = widget.entry;
    _text = TextEditingController(text: e?.title ?? '');
    _recipeId = e?.recipeId;
    _servings = e?.servings;
    _cook = e?.cookProfileId;
    _time = e?.atTime;
    _guests = e?.guests ?? 0;
    _overrides = {...?e?.eatingOverrides};
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _invalidate() =>
      ref.invalidate(mealEntriesProvider(mondayOf(widget.date)));

  Future<void> _setEating(String profileId, _Eating choice) async {
    final eating = switch (choice) {
      _Eating.automatic => null,
      _Eating.yes => true,
      _Eating.no => false,
    };
    setState(() => _busy = true);
    final result = await ref
        .read(mealsRepositoryProvider)
        .setEating(
          actor: ref.read(actingProfileProvider),
          date: widget.date,
          slot: widget.slot,
          profileId: profileId,
          eating: eating,
        );
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok():
        setState(() {
          if (eating == null) {
            _overrides.remove(profileId);
          } else {
            _overrides[profileId] = eating;
          }
        });
        _invalidate();
      case Err(:final failure):
        context.showFailure(failure);
    }
  }

  Future<void> _save(List<Recipe> recipes) async {
    final text = _text.text.trim();
    final recipe = recipes.where((r) => r.id == _recipeId).firstOrNull;
    final repo = ref.read(mealsRepositoryProvider);
    final actor = ref.read(actingProfileProvider);
    final entry = widget.entry;

    final clearing = text.isEmpty && recipe == null;
    setState(() => _busy = true);
    // An idea taken over as a recipe: the recipe first, then the meal that links it.
    final dish = recipe == null && _asRecipe ? _pickedDish : null;
    String? newRecipeId;
    if (dish != null && dish.ingredients.isNotEmpty && text == dish.name) {
      final saved = await repo.saveRecipe(
        actor: actor,
        recipe: Recipe(
          id: '',
          title: dish.name,
          servingsDefault: StarterDish.servings,
          ingredients: [for (final i in dish.ingredients) _ingredient(i)],
        ),
      );
      if (!mounted) return;
      switch (saved) {
        case Ok(:final value):
          newRecipeId = value;
          ref.invalidate(recipesProvider);
        case Err(:final failure):
          setState(() => _busy = false);
          context.showFailure(failure);
          return;
      }
    }
    final recipeId = recipe?.id ?? newRecipeId;
    final result = clearing
        ? await _clear(repo, actor, keepOverrides: true)
        : await repo
              .setMeal(
                actor: actor,
                date: widget.date,
                slot: widget.slot,
                recipeId: recipeId,
                freeText: recipeId == null ? text : null,
                servings: recipe == null ? null : _servings,
                cookProfileId: _cook,
                time: _time,
                guests: _guests,
              )
              .then((r) => r.map((_) {}));
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok():
        _invalidate();
        if (clearing && entry != null && entry.hasDish) {
          _offerUndo(actor, entry);
        }
        Navigator.of(context).pop();
      case Err(:final failure):
        context.showFailure(failure);
    }
  }

  /// Clears the slot. With [keepOverrides] the eating answers survive: a clear removes the
  /// row, so they are set again after it.
  Future<Result<void>> _clear(
    MealsRepository repo,
    String? actor, {
    required bool keepOverrides,
  }) async {
    final cleared = await repo.clearMeal(
      actor: actor,
      date: widget.date,
      slot: widget.slot,
    );
    if (cleared is Err<void>) return cleared;
    if (keepOverrides) {
      for (final override
          in (widget.entry?.eatingOverrides ?? const {}).entries) {
        final set = await repo.setEating(
          actor: actor,
          date: widget.date,
          slot: widget.slot,
          profileId: override.key,
          eating: override.value,
        );
        if (set is Err<void>) return set;
      }
    }
    return const Ok(null);
  }

  /// "Rückgängig" for the meal this sheet just cleared. Called before the sheet closes,
  /// while its messenger is still at hand.
  void _offerUndo(String? actor, MealEntry previous) => offerMealUndo(
    ScaffoldMessenger.of(context),
    ProviderScope.containerOf(context),
    l10n: context.l10n,
    actor: actor,
    previous: previous,
  );

  Future<void> _delete() async {
    final actor = ref.read(actingProfileProvider);
    final entry = widget.entry;
    setState(() => _busy = true);
    final result = await _clear(
      ref.read(mealsRepositoryProvider),
      actor,
      keepOverrides: false,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok():
        _invalidate();
        if (entry != null && entry.hasDish) _offerUndo(actor, entry);
        Navigator.of(context).pop();
      case Err(:final failure):
        context.showFailure(failure);
    }
  }

  /// Fills the title from one of the country's dishes. It is free text: a dish of the
  /// starter list has no recipe.
  void _pickDish(StarterDish dish) => setState(() {
    _recipeId = null;
    _pickedDish = dish;
    _text.text = dish.name;
    _text.selection = TextSelection.collapsed(offset: dish.name.length);
  });

  /// One ingredient of a starter dish as the recipe keeps it, named in the family's
  /// language (specs/07 "Starter meals").
  RecipeIngredient _ingredient(StarterIngredient i) => RecipeIngredient(
    rawName: (ref.read(starterMealsProvider).value ?? StarterMeals.empty)
        .ingredientName(i.key, starterTagFor(ref.read(appLocaleProvider))),
    quantity: i.amount,
    unit: context.starterUnit(i.unit),
  );

  /// Fills the title from a suggestion, linking its recipe when it has one.
  void _pickSuggestion(MealHistoryEntry meal) => setState(() {
    _pickedDish = null;
    _recipeId = meal.recipeId;
    _text.text = meal.title;
    _text.selection = TextSelection.collapsed(offset: meal.title.length);
  });

  Future<void> _pickTime() async {
    final picked = await showTimeWheel(
      context,
      initial: _time ?? const TimeOfDay(hour: 18, minute: 30),
      title: context.l10n.mealsTime,
    );
    if (picked != null) setState(() => _time = picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ww = context.ww;
    final theme = Theme.of(context);
    final recipes = ref.watch(recipesProvider).value ?? const <Recipe>[];
    final members = (ref.watch(membersProvider).value ?? const <Member>[])
        .where((m) => m.active)
        .toList();
    final recipe = recipes.where((r) => r.id == _recipeId).firstOrNull;
    final query = fold(_text.text.trim());
    final suggestions = recipe != null || query.isEmpty
        ? const <Recipe>[]
        : [
            for (final r in recipes)
              if (fold(r.title).contains(query)) r,
          ].take(5).toList();
    final isEntry = widget.entry != null;
    // Without a history (none yet, or the request failed) there are no suggestions.
    final ideas = _text.text.trim().isEmpty
        ? suggestMeals(
            ref.watch(mealHistoryProvider).value ?? const [],
            DateTime.now(),
          )
        : const MealSuggestions();
    // The country's typical dishes, without what the family cooks or has as a recipe
    // already: six at a time while the title is empty, the matching ones while typing.
    final offersDishes = recipe == null && starterMealsFit(widget.slot);
    final unknown = offersDishes
        ? unknownDishes(ref.watch(starterDishesProvider), [
            for (final m
                in ref.watch(mealHistoryProvider).value ??
                    const <MealHistoryEntry>[])
              m.title,
            for (final r in recipes) r.title,
          ])
        : const <StarterDish>[];
    final dishes = [
      for (final d in unknown)
        if (_dishFilter?.admits(d) ?? true) d,
    ];
    final dishIdeas = query.isEmpty
        ? mealIdeasPage(dishes, _ideasPage)
        : [
            for (final d in matchingDishes(dishes, query))
              if (d.folded != query) d,
          ];
    // The filter stays in reach while it hides every idea, so it can be taken back.
    final showIdeas =
        dishIdeas.isNotEmpty ||
        (query.isEmpty && _dishFilter != null && unknown.isNotEmpty);
    final picked = recipe == null && _pickedDish?.name == _text.text.trim()
        ? _pickedDish
        : null;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            Tokens.space4,
            0,
            Tokens.space4,
            Tokens.space4 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.mealsEditTitle(context.fullDate(widget.date)),
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: Tokens.space1),
              Text(
                context.planSlotLabel(widget.slot),
                style: theme.textTheme.bodyMedium?.copyWith(color: ww.ink2),
              ),
              const SizedBox(height: Tokens.space4),
              TextField(
                controller: _text,
                autofocus: !isEntry,
                decoration: InputDecoration(
                  labelText: l10n.mealsFieldLabel,
                  hintText: l10n.mealsFieldHint,
                  prefixIcon: Icon(
                    recipe == null ? Icons.edit_note : Icons.menu_book,
                  ),
                ),
                onChanged: (v) => setState(() {
                  if (recipe != null && v.trim() != recipe.title) {
                    _recipeId = null;
                  }
                }),
              ),
              if (!ideas.isEmpty) ...[
                const SizedBox(height: Tokens.space3),
                if (ideas.often.isNotEmpty)
                  _IdeaRow(
                    label: l10n.mealsUxSuggestOften,
                    meals: ideas.often,
                    onPick: _pickSuggestion,
                  ),
                if (ideas.often.isNotEmpty && ideas.rare.isNotEmpty)
                  const SizedBox(height: Tokens.space2),
                if (ideas.rare.isNotEmpty)
                  _IdeaRow(
                    label: l10n.mealsUxSuggestRare,
                    meals: ideas.rare,
                    onPick: _pickSuggestion,
                  ),
              ],
              if (showIdeas) ...[
                SizedBox(
                  height: query.isEmpty && ideas.isEmpty
                      ? Tokens.space3
                      : Tokens.space2,
                ),
                _DishRow(
                  label: l10n.mealsIdeasLabel,
                  dishes: dishIdeas,
                  onPick: _pickDish,
                  onMore: query.isEmpty && dishes.length > mealIdeaCount
                      ? () => setState(() => _ideasPage++)
                      : null,
                  filter: _dishFilter,
                  // Narrowing is for browsing: while typing, the name narrows.
                  onFilter: query.isEmpty
                      ? (f) => setState(() {
                          _dishFilter = f;
                          _ideasPage = 0;
                        })
                      : null,
                ),
              ],
              if (picked != null && picked.ingredients.isNotEmpty) ...[
                const SizedBox(height: Tokens.space3),
                Text(
                  l10n.mealsIdeaIngredients(StarterDish.servings),
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: Tokens.space1),
                Text(
                  [
                    for (final i in picked.ingredients.map(_ingredient))
                      [
                        starterAmount(i.quantity!),
                        if (i.unit != null) i.unit!,
                        i.rawName,
                      ].join(' '),
                  ].join(', '),
                  style: theme.textTheme.bodyMedium?.copyWith(color: ww.ink2),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.mealsIdeaAsRecipe),
                  subtitle: Text(l10n.mealsIdeaAsRecipeHelp),
                  value: _asRecipe,
                  onChanged: _busy
                      ? null
                      : (v) => setState(() => _asRecipe = v),
                ),
              ],
              if (suggestions.isNotEmpty) ...[
                const SizedBox(height: Tokens.space2),
                Text(
                  l10n.mealsSuggestionHelp,
                  style: theme.textTheme.bodySmall?.copyWith(color: ww.ink2),
                ),
                for (final r in suggestions)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.menu_book),
                    title: Text(r.title),
                    onTap: () => setState(() {
                      _recipeId = r.id;
                      _text.text = r.title;
                      _text.selection = TextSelection.collapsed(
                        offset: r.title.length,
                      );
                    }),
                  ),
              ],
              if (recipe != null) ...[
                const SizedBox(height: Tokens.space3),
                CountStepper(
                  label: l10n.mealsServings,
                  value: _servings ?? recipe.servingsDefault,
                  min: 1,
                  max: 50,
                  onChanged: (v) => setState(() => _servings = v),
                ),
                // The recipe opens over this sheet; Back returns here with
                // everything entered so far.
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () =>
                        context.push(Routes.recipeView, extra: recipe),
                    icon: const Icon(Icons.menu_book),
                    label: Text(l10n.mealsRecipeOpen),
                  ),
                ),
              ],
              const SizedBox(height: Tokens.space4),
              Text(l10n.mealsCook, style: theme.textTheme.titleSmall),
              const SizedBox(height: Tokens.space2),
              Wrap(
                spacing: Tokens.space2,
                runSpacing: Tokens.space2,
                children: [
                  ChoiceChip(
                    label: Text(l10n.mealsCookNobody),
                    selected: _cook == null,
                    onSelected: (_) => setState(() => _cook = null),
                  ),
                  for (final m in members)
                    ChoiceChip(
                      showCheckmark: false,
                      avatar: RingedAvatar(
                        selected: _cook == m.id,
                        child: CircleAvatar(
                          radius: 12,
                          backgroundColor: ww.member(m.color).ink,
                          child: Text(
                            m.initial,
                            // A fixed circle keeps its letter's size (see MemberAvatar).
                            textScaler: TextScaler.noScaling,
                            style: TextStyle(
                              color: ww.member(m.color).onInk,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      label: Text(m.displayName),
                      selected: _cook == m.id,
                      onSelected: (_) => setState(() => _cook = m.id),
                    ),
                ],
              ),
              const SizedBox(height: Tokens.space4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.mealsTime,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  OutlinedButton(
                    onPressed: _pickTime,
                    child: Text(
                      _time == null ? l10n.mealsTimeNone : context.time(_time!),
                    ),
                  ),
                  if (_time != null)
                    IconButton(
                      tooltip: l10n.mealsTimeNone,
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() => _time = null),
                    ),
                ],
              ),
              CountStepper(
                label: l10n.mealsGuests,
                value: _guests,
                min: 0,
                max: 20,
                onChanged: (v) => setState(() => _guests = v),
              ),
              const SizedBox(height: Tokens.space4),
              Text(l10n.mealsEatingTitle, style: theme.textTheme.titleSmall),
              const SizedBox(height: Tokens.space1),
              Text(
                l10n.mealsEatingHelp,
                style: theme.textTheme.bodySmall?.copyWith(color: ww.ink2),
              ),
              const SizedBox(height: Tokens.space2),
              for (final m in members)
                Padding(
                  padding: const EdgeInsets.only(bottom: Tokens.space2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 9,
                            backgroundColor: ww.member(m.color).ink,
                          ),
                          const SizedBox(width: Tokens.space2),
                          Text(m.displayName),
                        ],
                      ),
                      const SizedBox(height: Tokens.space1),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<_Eating>(
                          showSelectedIcon: false,
                          segments: [
                            ButtonSegment(
                              value: _Eating.automatic,
                              label: Text(l10n.mealsEatingAuto),
                            ),
                            ButtonSegment(
                              value: _Eating.yes,
                              label: Text(l10n.mealsEatingYes),
                            ),
                            ButtonSegment(
                              value: _Eating.no,
                              label: Text(l10n.mealsEatingNo),
                            ),
                          ],
                          selected: {
                            switch (_overrides[m.id]) {
                              null => _Eating.automatic,
                              true => _Eating.yes,
                              false => _Eating.no,
                            },
                          },
                          onSelectionChanged: _busy
                              ? null
                              : (s) => _setEating(m.id, s.single),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: Tokens.space4),
              // Delete sits on its own line: with the other two buttons it did not fit
              // a narrow phone in German.
              if (isEntry)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: _busy ? null : _delete,
                    icon: const Icon(Icons.delete_outline),
                    label: Text(l10n.mealsDelete),
                    style: TextButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                    ),
                  ),
                ),
              Row(
                children: [
                  const Spacer(),
                  TextButton(
                    onPressed: _busy ? null : () => Navigator.of(context).pop(),
                    child: Text(l10n.cancel),
                  ),
                  const SizedBox(width: Tokens.space2),
                  FilledButton(
                    onPressed: _busy ? null : () => _save(recipes),
                    child: Text(l10n.save),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The country's typical dishes as tappable chips with their pictures, a button for six
/// others and, with [onFilter], the choice of what the dishes are made with.
class _DishRow extends StatelessWidget {
  const _DishRow({
    required this.label,
    required this.dishes,
    required this.onPick,
    required this.onMore,
    required this.filter,
    required this.onFilter,
  });

  final String label;
  final List<StarterDish> dishes;
  final void Function(StarterDish dish) onPick;
  final VoidCallback? onMore;
  final DishFilter? filter;
  final void Function(DishFilter? filter)? onFilter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        if (onFilter != null) ...[
          const SizedBox(height: Tokens.space1),
          Wrap(
            spacing: Tokens.space2,
            runSpacing: Tokens.space1,
            children: [
              for (final f in DishFilter.values)
                FilterChip(
                  label: Text(switch (f) {
                    DishFilter.vegetarian => l10n.mealsIdeasVegetarian,
                    DishFilter.meat => l10n.mealsIdeasMeat,
                    DishFilter.poultry => l10n.mealsIdeasPoultry,
                    DishFilter.fish => l10n.mealsIdeasFish,
                  }),
                  selected: filter == f,
                  onSelected: (on) => onFilter!(on ? f : null),
                ),
            ],
          ),
        ],
        const SizedBox(height: Tokens.space1),
        if (dishes.isEmpty)
          Text(
            l10n.mealsIdeasNone,
            style: theme.textTheme.bodyMedium?.copyWith(color: context.ww.ink2),
          )
        else
          Wrap(
            spacing: Tokens.space2,
            runSpacing: Tokens.space2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final dish in dishes)
                ActionChip(
                  avatar: switch (mealIconAsset(dish.icon)) {
                    final asset? => EmojiPicture(asset, size: 18),
                    null => null,
                  },
                  label: Text(dish.name),
                  onPressed: () => onPick(dish),
                ),
              if (onMore != null)
                TextButton.icon(
                  onPressed: onMore,
                  icon: const Icon(Icons.refresh),
                  label: Text(l10n.mealsIdeasMore),
                ),
            ],
          ),
      ],
    );
  }
}

/// One suggestion row: a label and the meals as tappable chips. A recipe carries its icon.
class _IdeaRow extends StatelessWidget {
  const _IdeaRow({
    required this.label,
    required this.meals,
    required this.onPick,
  });

  final String label;
  final List<MealHistoryEntry> meals;
  final void Function(MealHistoryEntry meal) onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        const SizedBox(height: Tokens.space1),
        Wrap(
          spacing: Tokens.space2,
          runSpacing: Tokens.space2,
          children: [
            for (final meal in meals)
              ActionChip(
                avatar: meal.recipeId == null
                    ? null
                    : const Icon(Icons.menu_book, size: 16),
                label: Text(meal.title),
                onPressed: () => onPick(meal),
              ),
          ],
        ),
      ],
    );
  }
}
