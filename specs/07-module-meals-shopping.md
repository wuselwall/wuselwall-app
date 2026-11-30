# 07 — Modules: Meal Plan (A3) & Shopping List (A4)

Two modules in one document because the interesting part is the seam between them.

---

# Meal Plan (A3)

Implements FR-3.1 – FR-3.9.

## Deliberate minimalism

The failure mode of family meal planners is that they become recipe managers. Recipe
management is a large, satisfying problem to build and a small one to have. What this
household needs is an answer to "what are we eating on Thursday" that everyone can see.

So: **free text is a first-class citizen.** A meal plan entry with `free_text = "Pizza"`
is complete and valid. Recipes are an optional enrichment that unlock quantity-accurate
shopping generation. If recipes are mandatory, the plan will not get filled in, and an
empty meal plan is worse than a scribbled note on the fridge.

## Model

```
meal_plan_entry: (date, slot) ──▶ recipe  OR  free text
                 + servings, who cooks, who's eating
```

Slots are breakfast, lunch, dinner, snack. Most households only ever fill dinner; the
others cost nothing to have and stay collapsed in the UI until used.

`cook_profile_id` is the quietly useful field: it turns the meal plan into a fairness
instrument and, later, into an automatic calendar entry ("Papa cooks Thursday").

`attendee_profile_ids` was a "should have" (FR-3.3) until the wall display's week board
made it structural: the meal zone shows who is eating at home, so the field is now `M`
and needs a defaulting rule rather than an empty multi-select nobody fills in.

## Views

- **Week grid** (laptop, adult register): seven columns, editable inline, drag a meal to
  another day. This is where planning actually happens, once a week, on a real keyboard.
  A column keeps at least 176 px, so a dish of one long word ("Fischstäbchen") never
  breaks: seven columns from about 1260 px, four over two rows (Monday to Thursday,
  Friday to Sunday) on a tablet, one day per row on a phone.
- **Meal zone of the week board** (wall display): the bottom band of every day column,
  seven days at once — **one warm meal per day** (Mittag at the weekend, Abend on school
  days, with the slot named in the cell) plus, per member, whether they are eating at home
  (FR-8.4). The household eats one cooked meal a day; showing four slots on the wall would
  be three rows of "Hort" and "Schulbrot". A family that cooks at lunch and dinner sets
  `meals.warm_meal.*` to *both* and the cell holds lunch above dinner; one that never cooks
  sets *none* (2026-11-01). Read-only, and the reason `attendee_profile_ids` and `cook_profile_id` are
  worth filling in: on the wall they answer "wie viele koche ich heute?" without anyone
  asking. See [09](09-clients-and-ux.md#the-week-board).
  **Defaulting rule:** everyone is eating at home unless something says otherwise. A
  presence entry of `travel` or `away` that covers the meal's slot flips that member to
  "not eating" automatically, and the child whose Stundenplan has Hort past 14:00 is
  automatically out for Mittagessen. Both defaults are overridable per meal — the point
  is that the common case needs no input at all. The rule itself, the cutoff and which
  meal is the warm one are household settings ([21](21-household-settings.md#meals-m14)).
- **Recipe detail** (tablet): ingredients scaled to the planned servings, steps in large
  type — the tablet is propped against the toaster while someone cooks.

## Starter meals (2026-11-29)

A new family's meal editor has an empty title and no history, so "what are we eating on
Thursday" starts from nothing. The editor therefore offers the dishes families of the
household's country typically cook (issue #321):

- **Source.** `dictionary/starter/meals.txt`, rendered with the two files below by `scripts/starter-meals.mjs` into
  `app/assets/matching/starter_meals.json`: per country (DE, AT, CH, FR, ES, IT, GB, US) at
  least 50 dishes, most common first, each in German, English, French and Spanish, in the
  words of that country. The file is bundled; nothing is fetched and the server is not
  involved. The format and its rules are in `dictionary/README.md`.
- **Country and language.** The country is the first part of `household.region`, whatever
  the language: a French-speaking family in Switzerland sees the Swiss list in French.
  Liechtenstein reads the Swiss list, Ireland the British one. Without a region, or for a
  country the file does not have, it is the home of the app's language (DE, GB, FR, ES).
  Nothing about a household is assumed: a family that wants other dishes types them, and
  from then on its own history comes first.
- **Where.** Lunch and dinner only (the dishes are warm main meals), and only while no
  recipe is linked. With an empty title a row **Ideen** follows the family's own rows
  ("Oft bei uns", "Lange nicht gegessen") with six chips, the most common first; **Andere
  Ideen** turns to the next six and starts again after the last. While typing, the row
  holds up to five dishes that match (start of the name, then start of a word, then
  anywhere; folded like every search).
- **Never twice.** A dish whose folded name is in the family's history or among its recipes
  is not offered, so the row empties itself of what the family already cooks.
- **A tap** fills the title, exactly as if it had been typed; nothing else about the meal
  changes.
- **Pictures and kinds (issue #329).** Every dish has a picture, one of the dish pictures
  the app already has (specs/27), chosen when the file is rendered: the meal dictionary's
  picture for the dish's name, looking at what the dish is before what comes with it
  ("Schnitzel mit Pommes" is a schnitzel), else one for its tags. Every dish says what it
  is made with (exactly one of meat, poultry, fish, vegetarian, vegan, as it is usually
  made) and what kind it is (pasta, rice, potato, bread, soup, salad, oven, sweet, cold,
  quick, kids, festive). With an empty title, four chips above the ideas narrow them:
  **Vegetarisch** (vegan dishes included), **Fleisch**, **Geflügel**, **Fisch**; one at a
  time, a second tap takes it back, and the paging starts again. The kinds are in the
  bundle and not yet a filter.
- **What to buy.** `dictionary/starter/recipes.txt` gives each dish the two to ten things
  one buys for it, with amounts for four servings: no salt, pepper, oil or other basics,
  and no cooking steps — a shopping aid, not a cookbook. The amounts are ordinary home
  amounts written from general knowledge, not tested recipes. They refer to
  `dictionary/starter/ingredients.txt`, the **ingredient inventory**: each ingredient
  once, with its supermarket category and its shopping-list name in the four languages
  and, where they differ, the Swiss and Austrian word (the starter catalogue's names
  where it has the thing, so the list recognises it). The inventory is the base of a
  later pantry; today only the recipes use it.
- **Taking a dish over.** While the title is the picked dish's name, the editor lists what
  to buy ("Einkaufen für 4 Portionen: 400 g Spaghetti, …", named by the device's language
  and regional German) and a switch **Als Rezept speichern**, on by default. Saved with
  it, the dish becomes one of the family's recipes (`api.recipe_save`: the title, four
  servings, the ingredients with amount and unit, a count without a unit) and the meal
  links it, so the existing shopping generation (FR-3.6) works for it and the family
  corrects the recipe like any other. With the switch off, or the name changed, it is
  free text as before. A dish that is already a recipe of the family is not offered, so
  nothing is created twice.
- **The wish and the wall** are unchanged: a child's Wunschessen still chooses from the
  family's own meals.

- **Looking at the recipe.** Whenever the editor has a recipe linked (picked from the
  history or the matches, or a meal saved with one), **Rezept ansehen** under the servings
  opens the recipe's page over the sheet; Back returns to the sheet with everything
  entered so far. A dish just taken over has its recipe once it is saved: reopening the
  meal shows the link.

The rules are pure functions in `app/lib/features/meals/domain/meal_ideas.dart`. No server
change: a server learns nothing of the starter dishes until one is saved as a recipe.

## Capture: the tile picker

*Added 2026-09-02. Mockup: [`specs/mockups/shopping-quick-add.html`](mockups/shopping-quick-add.html)
— published at https://claude.ai/code/artifact/bad8116b-8bfc-424a-b045-2e8b58f83e3a*

FR-4.1 asks for three seconds. A text field with an autocomplete dropdown does not get
there one-handed in front of an open fridge, because it demands typing before it offers
anything. The picker inverts that, in the shape people already know from choosing an emoji:

- **Recents and frequents first, before any input.** Both come straight out of
  `catalog_item.last_purchased_at` and `purchase_count`; nobody curates a list of favourites.
  A household buys the same thirty things, and those thirty should cost one tap.
- **Typing narrows the tiles** rather than building a dropdown. Matching is deliberately
  forgiving — case, umlauts and aliases all fold together, so `klopapier` finds
  Toilettenpapier, `passata` finds passierte Tomaten. Prefix beats word-start beats
  substring, ties broken by purchase count.
- **`Enter` adds the top hit**, for the times someone does have a keyboard.
- **A "… neu anlegen" tile** closes the loop: an unknown name is added as free text and
  enters the catalogue on purchase, so it is an ordinary tile next time.
- **Quantity without a field.** Tap again for 2 ×, the small − takes one off. Anything more
  precise ("500 g Hackfleisch") is a long-press, or dictation via Shortcuts, which parses
  quantities anyway ([12](12-mcp-and-assistants.md)).
- **A swipe takes an item off** (adults only, [09](09-clients-and-ux.md#gestures)). It
  leaves the list at once; the `count −n` op is queued only once the 5 s **Rückgängig**
  has passed, so an undo never has to rebuild the item, who added it or its meals. The
  long press's dialog has **Entfernen** for the same, without a swipe.
- **The list itself is a drawer**, not a separate screen: what is already on it stays
  visible without leaving capture.
- **Offline is the normal case, not the error case.** Newly captured items show a
  "wartet" state until the outbox drains ([ADR-006](adr/ADR-006-offline-strategy.md)); iOS
  cannot send in the background, so the pending state is shown honestly rather than implied
  away.

### Starter catalogue (2026-10-31)

A new list has nothing bought, so its picker would be empty, and a family with a few
purchases has a grid of five tiles. The picker therefore fills up with **suggestions**
(issue #197):

- **Source.** `dictionary/starter/catalogue.txt`, rendered by `scripts/starter.mjs` into
  `app/assets/matching/starter.json` — per kind of list (`supermarket`, `drugstore`,
  `hardware`) and language tag (`de`, `de-CH`, `de-AT`, `en`, `fr`, `es`) the full list in
  popularity order, each with a category key and an optional picture key. The Swiss and
  Austrian lists carry their regional names already. The file is bundled; nothing is fetched.
- **Language and kind.** The tag is the app's locale (the family's German variant included),
  German for anything else. The app has no `kind` on a list, and the server is not changed
  for this, so the kind is told from the list's seeded categories: `produce` is a
  supermarket, `care` a drugstore, `tools` a hardware store, otherwise the default list is a
  supermarket and any other list has no suggestions.
- **Fill.** With no query, when the list's own catalogue has **fewer than 24 entries**, the
  grid continues after the family's tiles (pinned, recent, frequent — `rankTiles`,
  unchanged) with suggestions in popularity order up to 24 tiles in all, skipping names that
  are in the catalogue (compared folded) or already on the list. At 24 entries or more there
  are none.
- **Search.** With a query, suggestions that match by the same rules (prefix, word start,
  substring on the folded name; popularity order within a score) follow the catalogue's
  hits, without the names already shown, up to the same 24. They count as an exact match for
  the "… neu anlegen" tile, which keeps its place when nothing matches exactly, and Enter
  takes the first catalogue hit, else the first suggestion.
- **Look and long press.** A suggestion looks like a tile, a little quieter, with the hint
  "Vorschlag"; its picture comes from its `icon`, else from its category. It is not the
  family's yet: the long-press sheet offers only **Hinzufügen** and **Hinzufügen und
  bearbeiten**, never renaming, pinning or forgetting. A tap adds by name as for any tile; the
  catalogue entry arises when the trip is finished, so the suggestion gives way to it.
- **Picture bridge.** The server picks `icon_key` from a name it knows; it learns the new
  pictures later than the app. A catalogue entry or an item without one takes the picture
  the starter list gives its name.
- **Wall and children's register** use the same picker and show the same suggestions.

### Settled on 2026-09-02

| Question | Decision | Consequence |
|---|---|---|
| Tiles with a picture, or a text list? | **Tiles**, four per row | Every `catalog_item` gets an `icon_key`, which the server picks from its name (`app.catalog_icon_for`, since specs/29 the layered matcher over the shared dictionary `dictionary/shopping.txt`, DE with Swiss and Austrian words, EN, FR, ES, with typo tolerance; a name it does not know, or one whose words have no picture of their own, shows its category's icon). The app runs the same matcher on the device, so the picker proposes the right tile while the name is typed. The pictures are a bundled icon set (Fluent Emoji Flat, MIT, as specs/17 decides; `scripts/emoji-pictures.mjs`), never product photos — those would mean an outbound request per tile, which NFR-9 rules out |
| May the children add items? | **Yes**, on the same screen as everyone else | No kid mode on this path. Each row shows a dot in the adder's colour (FR-4.10), which settles "who put Gummibärchen on the list" without a rule |
| One list or several? | **Several** — the starter set is Supermarkt, Drogerie, Baumarkt; households rename, add and remove lists ([21](21-household-settings.md#shopping)) | FR-4.8 rises from `C` to `M` and moves into M1.1. Each list offers only its own categories, so the Baumarkt list never suggests bananas. Supermarkt is `is_default` |
| How do quantities work? | **Long press → free text** | No numeric field on the fast path. Tap counts up (2 ×, 3 ×); a long press opens one text field for "Bio", "500 g", "Dose", "E14 warmweiß". Parsed into quantity and unit only where unambiguous, kept verbatim regardless (FR-4.9) |

### On the wall

The same picker runs on the kitchen display, reached from the footer's shopping count
(FR-8.12), with two deliberate differences: the tiles are bigger, and **there is no search
field** — nobody types on a wall, so what the wall offers is recents, frequents and
categories, and anything else comes from a phone. It writes to the default list only.

Together with ticking a task and correcting who is eating, this is the third and last
mutation the kiosk allows.

The children can use this before they can spell — which is the argument for tiles over a
text field on its own, and the reason each item records who added it.

## Recipes

`recipe` + `recipe_ingredient`. Ingredients hold a `raw_name`, an optional quantity and
unit, and an optional `catalog_item_id` link. That link is what makes shopping generation
accurate; without it, generation still works but falls back to string matching.

Scaling: `servings` on the plan entry versus `servings_default` on the recipe gives a
ratio applied to every quantity. Round sensibly — nobody buys 1.33 onions. Round up to
sane purchase units and note the residue.

**Not in v1:** nutrition data, photos beyond one image, step timers, shopping by
supermarket availability, meal-plan templates, AI meal suggestion. FR-3.8 (suggest from
history, "not cooked in 60 days") is the highest-value follow-up and needs no AI at all —
just a query.

## Switching the module off (ADR-024, 2026-11-30)

The meal plan is the module `meals` (Essen); a guardian switches it with `module.meals`
under Einstellungen → Familie → Funktionen. Off hides it and deletes nothing.

- **Guarded** (migration `20261130112000_module_meals.sql`, `app.module_guard`):
  `app.recipe`, `app.recipe_ingredient` and `app.meal_plan_entry`. While off, the
  household's devices read none of their rows (`api.recipes`, `api.recipe_ingredients`,
  `api.meal_plan_entries` and `api.meal_history` come back empty, so an older app shows an
  empty plan), and every write (`recipe_save`, `recipe_delete`, `meal_set`, `meal_clear`,
  `meal_move`, `meal_eating_set`) is refused with `WW-MOD-001`.
- **Left out while off**, by readers that act as the owner: the assistant's and Siri's
  context (`app.key_context`: the parts `meals` and `recipes` answer with empty lists) and
  the week review (`api.week_review`: no meals, no "cooked" or "wish on the table"
  highlight). The week board reads the plan with the caller's JWT and finds nothing. The
  household export still carries the plan.
- **Not guarded**: `app.meal_wish` and `app.tradition_meal` belong to the rituals module
  (Wunschessen, traditions), even though they point at a meal or a recipe; the shopping
  seam (`api.meal_shopping_preview`, `api.meal_shopping_generate`, `app.meal_shopping_rows`,
  `app.shopping_item.source_meal_entry_ids`) is the shopping module's intake contract
  (#345).
- **Cascades pass while off**: deleting the household takes the plan along, and a
  cascade's `ON DELETE SET NULL` (forgetting a shopping tile that a recipe names, deleting a
  member who is a meal's cook) clears the reference, because the guard lets writes from a
  cascade through (pgTAP `350_module_meals`).
- **In the app** the module's reads (`mealEntriesProvider`, `recipesProvider`,
  `mealHistoryProvider`) answer with nothing and never ask the server while it is off. The
  plan offers **Einkaufsliste füllen** only while the shopping module is on. What the
  rituals show in the plan (the wishes above the week, a tradition's meal on its day, "Wunsch
  von …" on a meal) comes through the plan's slots (`features/meals/application/meals_slots.dart`)
  and is absent while the rituals are off.

---

# Shopping List (A4)

Implements FR-4.1 – FR-4.8. This is the module the family will touch most often, and the
only one with a hard offline requirement.

## The three-second rule

FR-4.1 says an item must be capturable in under three seconds. Everything below follows
from it.

- A single always-focused input at the top of the list. Type, press enter, it is added.
  No modal, no category picker, no quantity field in the way.
- Autocomplete from `catalog_item`, ranked by purchase frequency and recency, using a
  trigram index. Typing "mil" offers "Milch" as the first suggestion by the third
  keystroke.
- Category and default unit are inferred from the matched catalogue entry. The user is
  never asked; they can correct it afterwards if they care, and they usually will not.
- A "recent items" grid of the twenty most-bought items as tappable chips — for the wall
  display and for the children, tapping beats typing.
- No confirmation, no toast that steals focus. The item appears in the list and the input
  is ready for the next one.

Anything that adds a step here costs more than it looks like it does, because it is paid
several times a day, usually while doing something else.

## Shopping in the store

- Items grouped by category; categories ordered by `store_section_order` for the selected
  store, so the list reads in walking order. Setting this up once per store takes five
  minutes and removes most of the backtracking from a shopping trip.
- Tick targets at least 56 px tall — this is used one-handed, with a trolley, in a coat.
- Ticking moves the item to a collapsed "in the trolley" section with an undo, rather
  than removing it. An accidental tick must be recoverable without thought.
- A "finish shopping" action archives everything ticked: status `bought`, catalogue
  counters incremented, list cleared. Archived items are the training data for
  autocomplete.

### Two modes (2026-10-31, reworked the same day)

The list has two explicit modes on the adult and the children's register; the wall keeps
its single combined view and has no control. The reason is space and the right controls
for each situation: at home the screen is for putting things on the list, in the aisle it
is for ticking them. There is no switch on the list: planning is the tab, the shopping
trip is a page of its own.

- **Plan** ("Planen") is the normal shopping tab inside the home shell (app bar and bottom
  navigation stay). The list chips, the search field and the tile grid (at most 30% of the
  screen height, between 112 and 240 px, ending in a row cut to its pictures so that it
  reads as "more below" and is still a target), and the items by category in walking order as
  plain rows with the item's picture instead of a checkbox. A tap opens the item sheet
  (below), a swipe removes it (adults), "−" lowers a count. Ticked items stay in the
  collapsed trolley, where a tap un-ticks, so nothing is hidden from someone planning
  while another is in the store. The bottom bar has the history and "Einkaufen gehen",
  which sets the mode to Shop and pushes the trip route.
- **Shop** ("Einkaufen") is the route `/shopping/trip` (`ShoppingTripPage`), outside the
  home shell like the other full-screen pages: no app bar and no bottom navigation until
  the mode is left ([09](09-clients-and-ux.md)). A slim top row names the list and its open
  count ("Supermarkt · 5"); then the tick rows of the section above, with the 800 ms
  settle, the trolley and the end-of-trip celebration unchanged, and without "−". The
  top row also holds "Einkauf beenden" at its end, as a tonal button: the one action per
  trip sits out of the thumb's way, where two ticks in a row cannot press it by accident
  (decided 2026-10-31). The bottom bar is `[Planungsmodus] … [Hinzufügen]`: "Hinzufügen",
  at the end and the primary button, opens the same picker as Plan in a bottom sheet that
  stays open for several items; "Planungsmodus", a text button at the start, sets the mode
  back to Plan and pops; "Einkauf beenden" confirms, finishes and then does the same. The
  system back and the swipe back also set the mode to Plan.
- The last mode is **kept on the device** (secure storage, `plan` | `shop`; the demo and the
  tests use a memory store). When the shopping tab builds while the stored mode is Shop and
  the trip page is not already open, it pushes the trip once, so a phone closed in the
  store reopens into the trip. No heuristic on ticked items any more. The wall never
  pushes.

**The item sheet** replaces the edit dialog: a modal bottom sheet opened by a tap on a plain
row (Plan) and by a long press on any row. Its title is the item's name (with the meal icon
and "Für: …" lines for an item from the meal plan); a stepper `[−] n [+]` with 48 px
targets (56 on the children's register) changes the count at once through the outbox
(`count` ops, offline-capable), "−" stops at 1 (taking an item off is "Entfernen", adults
only); the note (`maxLength` 40) is saved on "Fertig" or when the sheet closes; the
category is a horizontally scrolling row of chips ("Ohne Kategorie", then the list's
categories in walking order) and a tap saves at once.

**Quantities** show as a bold "2×" pill (primary container) right after the name in both
row kinds when `count > 1`; the subtitle carries only the note. The pill is excluded from
semantics; the row's semantics value carries "2 ×" and the pending state.

Categories are also set automatically: when the catalogue knows no category for a new item,
the server infers one from its name by a word list (German and English) and flags the item
(`category_auto`, `shopping_apply` and the item view carry it; the catalogue entry carries
the same flag), and a supermarket list is seeded with a `snacks` category between `pantry`
and `frozen`. While the flag is set the item sheet says "Kategorie automatisch aus dem
Namen gewählt"; any category chosen by a person clears it (the outbox projection does the
same locally). An app talking to an older server reads a missing flag as false.

**Pinned tiles.** Anyone with a connection can pin a catalogue tile from its
long-press menu ("Kachel anheften" / "Anheften aufheben", `shopping_catalog_pin`,
online-only like rename and forget). Pinned tiles come first in the picker, most bought
first and then by name, ahead of the recent/frequent ranking; with a query a pinned match
ranks above others of the same score. A pinned tile shows a small pin.

### Telling the others (added 2026-11-14, issue #242)

A family asked on 2026-11-14: when an adult starts the shopping, can the other adults be
told, in case they need something? It must be switchable off in the settings. The point is
timing: a message after the shopper has left the shop is worth nothing, one while the list
can still grow is worth a lot.

**Who is told, and when.**

- The trigger is the button **Einkaufen gehen** on the Shopping tab, and only the button.
  A phone that was closed in the store and reopens on the trip page announces nothing by
  itself (see "Two modes").
- Told is every *other* adult (profile kind `adult`: guardians and adult members alike)
  whose `notify.shopping_start` is on. Never the shopper, never a child, never the wall
  display. A child's own trip is not recorded (the kids' register can have a Shopping tab);
  a kiosk device cannot call the functions at all.
- The shopper sees "Die anderen Erwachsenen sehen, dass du einkaufst." once after the tap,
  and only when the trip is new and at least one adult is told. A person who switched the
  setting off is not counted. A failed call (no network in the car park) shows nothing: the
  message is a courtesy and the trip works without it.
- **One trip, told once.** A trip is the shopper's visit to one list. Tapping the button
  again while the trip runs, or within 30 minutes after the shopper left Einkaufen,
  continues the same trip and tells nobody again. A trip on another list is a trip of its
  own and ends the shopper's earlier one.
- **The trip ends** when the shopper leaves Einkaufen (**Planen**, the system back, or
  after **Einkauf beenden**), and by itself two hours after it started. The notice is gone
  for the others at that moment, or earlier when they tap **Gesehen**.

**Three surfaces.**

| Surface | When | What |
|---|---|---|
| Notice on **Heute** | always, while the trip runs and the person has not dismissed it | a card "Sabine kauft gerade ein (Supermarkt). Brauchst du noch etwas?" with **Zur Liste** (opens the Shopping tab on that list) and **Gesehen** (hides it for that person only). A new kind `shopping` of the Today notices ([20](20-onboarding.md), `api.notices`). A closed app shows it as soon as it is opened during the trip |
| Banner | the moment the notice arrives, the app running and in front | a snack bar at the bottom with the same text and **Zur Liste**, for ten seconds |
| Local notification | the moment the notice arrives, the app running out of sight, on a personal phone that allows notifications | "Sabine geht einkaufen" / "Brauchst du noch etwas? Setz es auf die Liste „Supermarkt“." Where it cannot be shown, the banner waits and appears when the app comes back to the front, if the trip still runs |

Each trip is announced once per device (banner or notification, not both). The notices
already on Today when the app starts, or when another person takes a shared device, are not
announced: the card says it. The banner and the notification exist only in the adult
register; a child's device and the wall fetch no notices for it.

**The limit, stated plainly.** A self-hosted server cannot push to the store app
([14 Q47](14-open-questions.md): APNs and FCM accept pushes only from the app's
credentials). So the notification arrives only while the app is running: open, or just put
aside. An iPhone suspends an app seconds after it leaves the screen, and Android keeps it
for a while at most. A **closed app is not reached**; it shows the notice on Heute when it
is opened during the trip. The owner chose this scope on 2026-11-14 (Realtime and a local
notification, no relay). **Approved 2026-11-15 in #243:** the project will build the
optional encrypted relay of [ADR-022](adr/ADR-022-encrypted-push-relay.md), APNs direct
for iOS and FCM for Android, with shopping first in
[#274](https://github.com/wuselwall/wuselwall-app/issues/274). That implementation and
physical closed-phone evidence are still open. Until it ships, the guide and the
setting's help keep the current running-app limit.

**Data and contract.**

```
app.shopping_run
  id, household_id, list_id, profile_id (the shopper), started_at, ended_at (null: running)
```

RLS is enabled and forced, with no policy for devices: nobody reads the table directly, only
the functions below and `app.notices_for`. It is a signal, not a record: rows older than a
day are deleted at the next start, it is not in the household export (listed as excluded in
pgTAP `145`), and the finished trip with its items stays `app.shopping_trip`. Every start and
end is audited (`shopping_run`, `start` / `end`).

| Function | Who | What |
|---|---|---|
| `api.shopping_start(p_actor, p_list default null)` → `{id, new, told}` | an adult, not a kiosk (`kiosk_forbidden`) | records the trip on the list (null: the default list) and broadcasts on the household channel, topic `shopping`. `new` is true when the others are told now, false when a running or just-left trip (under 30 minutes, started under two hours ago) is continued; `told` is the number of adults reached. A child gets `{id: null, new: false, told: 0}` and nothing is recorded. One trip per shopper at a time (advisory lock); a trip on another list ends |
| `api.shopping_leave(p_actor)` | any member, not a kiosk (`kiosk_forbidden`) | ends the shopper's running trip and broadcasts |

`api.notices` and `app.notices_for` return one more kind, `shopping`, with `name` the
shopper, `profile_id` the shopper's profile, `at` the start, and a new key `data`
`{list_id, list_name}` (null for every other kind). The notice key is `shopping:<trip id>`,
and `notice_dismissal` accepts that prefix. A notice shows only for a running trip younger
than two hours, to an adult whose setting is on, never to its shopper.

Setting `notify.shopping_start`: scope member, self-service, boolean, **on by default**
([21](21-household-settings.md#notifications)). Under Einstellungen → Erinnerungen on a
personal phone, and in the Personal settings group (Basic). Off: that person gets neither the
notice nor the notification, and the shopper's `told` is one lower.

**Compatibility.** `api_version` stays 1 (additive: a table, two functions, a setting, a
notice kind and a notice key). `api.server_info` announces the feature `shopping-start`; an
app on an older server calls nothing and nothing changes. The previous app release calls
neither function, ignores a notice kind it does not know and lists the setting under
Advanced by its key. App side: `ShoppingRepository.startTrip` / `leaveTrip`,
`ShoppingStartHost` (around the app, listens to the notices and announces),
`NotificationScheduler.show`, `NoticeKind.shopping`. Migration
`20261114100000_shopping_start_notice.sql`, pgTAP `305_shopping_start.test.sql`.

## Offline — the one place it is non-negotiable

Supermarket connectivity is unreliable, and a shopping list that fails in a shop is
worthless. This module, and only this module, gets full offline support
([ADR-006](adr/ADR-006-offline-strategy.md)).

**Mechanism** *(built 2026-10-12)*:

1. The app keeps the server's last state mirrored in a local SQLite database (drift):
   the open items, lists, categories and catalogue, as the JSON the `api` views return.
2. Every item change is appended to an **outbox** table first. An op carries a
   client-generated UUIDv7 `op_id` and the acting profile at the moment it was made (a
   shared tablet queues several people's changes). A new item also gets its id on the
   device, so ticking an item added offline needs no round trip.
3. The UI renders the mirror with the outbox replayed on top (`projectShopping`, one pure
   function with the server's rules), so it is identical online and offline. Items touched
   by a pending op are marked "wartet".
4. The outbox drains in order to `api.shopping_apply(p_actor, p_ops)` on every change,
   when the network returns, on app resume and on a `shopping` invalidation; failed sends
   retry after 2, 5, 15, 30 and 60 seconds. The server records each `op_id` once
   (`app.shopping_op`), so a resent batch — the response was lost, the app was killed
   mid-request — comes back as `duplicate` and changes nothing.
5. The function returns a status per op and the household's open items; those replace the
   mirror's, and every reported op leaves the outbox.

| Op | Effect | Idempotent because |
|---|---|---|
| `add` | New item under the client's id, or +1 on an open item of the same folded name (then the client id becomes an alias of it) | `op_id`; an existing id is skipped |
| `check` | Sets ticked or unticked — absolute, not a toggle | It is absolute |
| `count` | ±n; at zero the item is removed | `op_id` |
| `spec`, `category` | The free-text note, the category | They are absolute |
| `finish` | Ends the trip under a client-generated trip id | `op_id`; an existing trip is skipped |

Lists, the default list and history stay online-only: they are rare, and none of them is
done in the aisle.

**Outcomes per op:** `applied`; `duplicate` (seen before); `skipped`, when there is
nothing left to act on — the item was removed or bought meanwhile, the tombstone wins;
`rejected`, with its domain code (a category deleted meanwhile, a profile no longer in the
household). A rejected op affects only itself and is reported once as a message; the rest of
the batch goes through, so one bad op can never block the outbox behind it.

**Conflict handling**, in ascending order of interest:

- *Two people add the same item.* Whichever add reaches the server second merges into the
  first: one entry, "2 ×", and the second device's id keeps working as an alias.
- *Two people tick the same item.* Idempotent. Last writer records `checked_by`; nobody
  notices or cares.
- *One person edits a quantity while another ticks it.* Different fields, no conflict.
- *Two people change the same field.* The op that reaches the server last wins. The order
  is the server's arrival order, not device clocks, which drift; for a shopping list that is
  the honest choice, and it is what everyone sees on the next refresh.
- *One person deletes while another edits.* Tombstone wins. The editor sees it vanish on
  sync. Acceptable for a shopping list; it would not be for a bank ledger.

**The web build** (the laptop) keeps the mirror and outbox in memory: the laptop is online,
a reload refetches, and an unsent change survives a dropped request but not a closed tab.
The phones and tablets keep both in SQLite across restarts.

Important limitation to design around: **iOS gives no reliable background execution.**
The outbox may not drain while the app is closed; it drains when the app is next resumed
with a connection (Android may drain it earlier via a background job, but nothing relies
on that). So the UI shows unsynced state honestly — a banner "3 Änderungen warten aufs Senden"
and a mark on each waiting item — rather than pretending everything is saved.

Native storage is not evicted the way Safari's was, but the local database is still a
cache, never the store of record. The outbox is the only thing in it that is not
reconstructible from the server, so keep it small and drain it eagerly.

## Live updates

While online, a trigger broadcasts `shopping:changed` over Supabase Realtime and every
connected device refetches within a couple of seconds (FR-4.6). Two people shopping in different aisles is a real
use case and one of the moments the app visibly earns its keep.

---

# The seam: meal plan → shopping list

The feature that makes both modules worth more than the sum of their parts.

**Flow:** in the week grid, select a date range → "Generate shopping list" → a preview
appears → adjust → commit.

**What generation does:**

1. Collect ingredients from every recipe-linked entry in the range, scaled by servings.
2. Aggregate by `catalog_item_id` where linked, by normalised name otherwise, converting
   within a dimension (500 g + 0.5 kg = 1 kg; ml and l; pieces stay pieces). Never
   convert across dimensions.
3. Present a **preview with checkboxes**, pre-unchecking staples ("salt", "olive oil")
   that the household almost certainly has. Which items are staples is learned from a
   flag on `catalog_item`.
4. On commit, create `shopping_item` rows with `source_meal_plan_entry_id` set, and stamp
   `shopping_generated_at` on the entries so a second run does not duplicate them.
5. In the list, generated items show a small icon; tapping it reveals "for Thursday's
   lasagne" (FR-3.7). This is what makes it safe to delete something from the list —
   you can see what you are about to leave out.

**The preview step is mandatory, not optional.** Fully automatic generation dumps thirty
items including four kinds of flour into the list, the human has to weed it, and after
two attempts the feature is never used again. The preview is the difference between a
feature that works and one that is technically present.

**Through the intake (2026-11-29, ADR-024, issue #345).** Step 4 no longer writes shopping
rows from the meal plan. `api.meal_shopping_generate` hands the chosen lines to
`app.shopping_intake(household, actor, items, source)`, the one function through which any
module puts items on a list: shopping picks the default list, merges with an open item of
the same name (one more, both quantities kept, as any add), takes the category from the name
and answers per item `added`, `merged` or `already` (an item asked for `once` that is open
already). The preview asks `app.shopping_intake_preview` for the name a catalogue-linked line
shows and whether it is on the list. An item records where it came from in
`shopping_item.source`, `[{"module", "ref": [...]}]` (for the meal plan, the meal entries);
`source_meal_entry_ids` is still written for the previous app release. With the shopping list
switched off, preview and generate refuse with `WW-MOD-001` (hint `module_off`).

---

# Switching the module off (ADR-024, 2026-11-29)

A guardian switches the shopping list off with `module.shopping` (Einstellungen → Familie →
Funktionen). Migration `20261130111000_module_shopping.sql`, pgTAP `345_module_shopping`.

**Guarded** (`app.module_guard`): `shopping_list`, `shopping_item`, `shopping_trip`,
`shopping_category`, `catalog_item`, `shopping_op`, `shopping_item_alias`, `shopping_run` and
`match_correction`. While off, every write to them refuses with `WW-MOD-001` (including a job's
or a migration's write for that household), and the household's devices read none of their rows:
the `api.shopping_*` views and `api.match_corrections` come back empty, which an older app shows
as an empty list. The data stays and is in the export; switched on again, everything is back.

**Not guarded:** `app.match_word`, the server's dictionary, which belongs to no household; and
the meal plan's tables, including `recipe_ingredient.catalog_item_id` (a column of meals that
points at the catalogue).

**Functions that answer differently while off:** `app.shopping_target_list` refuses with
`WW-MOD-001`, so every write that names a list says why; `app.shopping_ensure_lists` creates no
list (a family created without the shopping list gets none until it is switched on);
`api.shopping_apply` refuses the whole batch (it used to answer the open items, read as the
owner); `app.notices_for` shows no trip in progress; the meal plan's preview and generate refuse.
No server job touches a shopping table. Deleting a household or deactivating a member works
while off.

**The app** reads `module.shopping` with the other settings. While off, the sync fetches and
sends nothing and the list reads empty; the learned words, the meals behind an item, the trip
history and the trip notice (banner and local notification) ask the server nothing. Changes
still in the outbox **stay on the device**: they are sent when the module is on again, and the
server skips what no longer applies. If the server refuses a batch with `module_off` before the
device learned the switch, the outbox is kept, not dropped and not retried by a timer, and the
settings are fetched again. `household.kid_shopping` stays a switch of its own and combines with
this one: with the module off nobody sees a list, whatever the children's switch says.
