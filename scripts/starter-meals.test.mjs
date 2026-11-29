import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import {
  DIETS,
  LANGUAGES,
  MIN_DISHES,
  load,
  parseIngredients,
  parseMeals,
  parseRecipes,
  pictureFor,
  render,
  renderJson,
} from './starter-meals.mjs';

const root = new URL('../', import.meta.url);
const read = (file) => readFileSync(new URL(file, root), 'utf8');

const list = (prefix, n = MIN_DISHES) => Array.from({ length: n }, (_, i) => `${prefix} ${i + 1}`).join(', ');
const country = (code, n = MIN_DISHES) =>
  `[${code}]\n${LANGUAGES.map((tag) => `  ${tag}: ${list(`${tag} Gericht`, n)}`).join('\n')}\n`;

const INGREDIENTS = `
# a comment
carrot -> produce
  de: Karotten
  en: carrots
  fr: carottes
  es: zanahorias
  de-CH: Rüebli

minced_beef -> meat_fish
  de: Rinderhackfleisch
  en: minced beef
  fr: bœuf haché
  es: carne picada de ternera
`;
const recipes = (code, n = MIN_DISHES, line = (i) => `en Gericht ${i} | meat, pasta | minced_beef: 500 g; carrot: 1.5 pc`) =>
  `[${code}]\n${Array.from({ length: n }, (_, i) => `${String(i + 1).padStart(2, '0')} | ${line(i + 1)}`).join('\n')}\n`;
const words = new Map([['pizza', 'pizza'], ['schnitzel', 'meat'], ['pommes', 'fries'], ['suppe', 'soup'], ['fish and chips', 'fish']]);

test('parses countries and their four languages in order', () => {
  const countries = parseMeals(`# a comment\n${country('DE')}\n${country('CH', 52)}`);
  assert.deepEqual(countries.map((c) => c.country), ['DE', 'CH']);
  assert.equal(countries[0].names.de.length, MIN_DISHES);
  assert.equal(countries[1].names.es[51], 'es Gericht 52');
});

test('refuses a short list, a missing language, a duplicate and a long name', () => {
  assert.throws(() => parseMeals(country('DE', MIN_DISHES - 1)), /at least 50 are needed/);
  assert.throws(() => parseMeals(country('DE').replace(/\n {2}es:.*\n/, '\n')), /has no "es" line/);
  assert.throws(() => parseMeals(country('DE').replace('de Gericht 2,', 'DE  gericht 1,')), /appears twice/);
  assert.throws(() => parseMeals(country('DE').replace('de Gericht 2,', `${'x'.repeat(41)},`)), /longer than 40/);
  assert.throws(() => parseMeals(country('DE').replace('fr Gericht 50', 'fr Gericht 50, fr Gericht 51')), /differ in length/);
  assert.throws(() => parseMeals(`${country('DE')}${country('DE')}`), /duplicate country/);
  assert.throws(() => parseMeals('  de: Pizza\n'), /before the first \[country\]/);
  assert.throws(() => parseMeals(country('DE').replace('  de:', '  it:')), /unknown language/);
});

test('parses the inventory and refuses what a family could not tell apart', () => {
  const items = parseIngredients(INGREDIENTS);
  assert.deepEqual(items.map((i) => [i.key, i.category]), [['carrot', 'produce'], ['minced_beef', 'meat_fish']]);
  assert.equal(items[0].names['de-CH'], 'Rüebli');
  assert.throws(() => parseIngredients(INGREDIENTS.replace('-> produce', '-> garden')), /unknown category/);
  assert.throws(() => parseIngredients(INGREDIENTS.replace('  fr: carottes\n', '')), /has no "fr" name/);
  assert.throws(() => parseIngredients(INGREDIENTS.replace('de-CH: Rüebli', 'de-CH: Karotten')), /repeats the de name/);
  assert.throws(() => parseIngredients(INGREDIENTS.replace('en: minced beef', 'en: Carrots')), /names both/);
  assert.throws(() => parseIngredients(`${INGREDIENTS}\ncarrot -> produce\n`), /duplicate ingredient/);
  assert.throws(() => parseIngredients(INGREDIENTS.replace('de: Karotten', 'de: Karotten, Möhren')), /separator/);
});

test('parses the recipes against the dishes and the inventory', () => {
  const countries = parseMeals(country('DE'));
  const ingredients = parseIngredients(INGREDIENTS);
  const parsed = parseRecipes(recipes('DE'), countries, ingredients);
  assert.equal(parsed.DE.length, MIN_DISHES);
  assert.deepEqual(parsed.DE[0], {
    line: 2,
    name: 'en Gericht 1',
    diet: 'meat',
    kinds: ['pasta'],
    ingredients: [{ key: 'minced_beef', amount: 500, unit: 'g' }, { key: 'carrot', amount: 1.5, unit: 'pc' }],
  });
  const bad = (line) => () => parseRecipes(recipes('DE', MIN_DISHES, (i) => (i === 3 ? line : `en Gericht ${i} | vegan | minced_beef: 1 g; carrot: 1 pc`)), countries, ingredients);
  assert.throws(bad('en Gericht 4 | vegan | minced_beef: 1 g; carrot: 1 pc'), /is "en Gericht 3" in meals.txt/);
  assert.throws(bad('en Gericht 3 | pasta | minced_beef: 1 g; carrot: 1 pc'), /exactly one of/);
  assert.throws(bad('en Gericht 3 | meat, fish | minced_beef: 1 g; carrot: 1 pc'), /exactly one of/);
  assert.throws(bad('en Gericht 3 | meat, tasty | minced_beef: 1 g; carrot: 1 pc'), /unknown tag "tasty"/);
  assert.throws(bad('en Gericht 3 | meat | minced_beef: 1 g; onion: 1 pc'), /"onion" is not in ingredients.txt/);
  assert.throws(bad('en Gericht 3 | meat | minced_beef: 1 cup; carrot: 1 pc'), /unknown unit "cup"/);
  assert.throws(bad('en Gericht 3 | meat | minced_beef: 1 g; minced_beef: 2 g'), /"minced_beef" twice/);
  assert.throws(bad('en Gericht 3 | meat | minced_beef: 1 g'), /a dish has 2 to 10/);
  assert.throws(bad('en Gericht 3 | meat | minced_beef 1 g; carrot: 1 pc'), /not "ingredient: amount unit"/);
  assert.throws(() => parseRecipes(recipes('DE', MIN_DISHES - 1), countries, ingredients), /50 dishes in meals.txt and 49 here/);
  assert.throws(() => parseRecipes(`${recipes('DE')}${recipes('XX', 1)}`, countries, ingredients), /no dish 1 in meals.txt|not a country/);
});

test('a dish takes the picture of what it is, not of what comes with it', () => {
  assert.equal(pictureFor(['Schnitzel mit Pommes'], ['meat'], words), 'meat');
  assert.equal(pictureFor(['Fish and Chips'], ['fish'], words), 'fish');
  assert.equal(pictureFor(['Kartoffelsuppe'], ['vegetarian'], words), 'soup');
  assert.equal(pictureFor(['Cordon bleu mit Pommes'], ['meat', 'potato'], words), 'meat');
  assert.equal(pictureFor(['Etwas', 'Pizza casera'], ['vegetarian'], words), 'pizza');
  assert.equal(pictureFor(['Etwas'], ['poultry', 'rice'], words), 'chicken');
  assert.equal(pictureFor(['Etwas'], ['vegan'], words), 'vegetables');
});

test('renders dishes with their tags, picture and ingredients', () => {
  const countries = parseMeals(country('DE'));
  const ingredients = parseIngredients(INGREDIENTS);
  const json = render(countries, ingredients, parseRecipes(recipes('DE'), countries, ingredients), words);
  assert.deepEqual(Object.keys(json.countries.DE.names), LANGUAGES);
  assert.deepEqual(json.countries.DE.dishes[0], {
    diet: 'meat', kinds: ['pasta'], icon: 'pasta', ingredients: [['minced_beef', 500, 'g'], ['carrot', 1.5, 'pc']],
  });
  assert.equal(json.ingredients.carrot.names['de-CH'], 'Rüebli');
  assert.deepEqual(JSON.parse(renderJson(json)), json);
});

test('the committed sources are valid, cover the home country of every language and are rendered', () => {
  const { countries, recipes: all, json } = load();
  const codes = countries.map((c) => c.country);
  // What the app falls back to without a region (starterMealsCountry in the app).
  for (const home of ['DE', 'GB', 'FR', 'ES']) assert.ok(codes.includes(home), `no [${home}]`);
  // Every filter of the app finds something in every country but vegan, which it folds into vegetarian.
  for (const code of codes) {
    for (const diet of DIETS.filter((d) => d !== 'vegan')) assert.ok(all[code].some((r) => r.diet === diet), `[${code}] has no ${diet} dish`);
  }
  assert.equal(read('app/assets/matching/starter_meals.json'), renderJson(json));
});

test('every picture of a dish is one the app has', () => {
  const keys = read('app/lib/features/rituals/domain/meal_icons.dart').match(/const mealIconKeys = \[([^;]*)\];/)[1].match(/'([a-z_]+)'/g).map((k) => k.slice(1, -1));
  const { json } = load();
  for (const c of Object.values(json.countries)) for (const d of c.dishes) assert.ok(keys.includes(d.icon), `unknown picture "${d.icon}"`);
});
