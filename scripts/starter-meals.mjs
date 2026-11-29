#!/usr/bin/env node
// Renders the starter meals (issue #321) from their human-written source:
//   node scripts/starter-meals.mjs build     (from the repo root)
//   node scripts/starter-meals.mjs check     exits 1 if the committed JSON is stale or the source invalid
//   node scripts/starter-meals.mjs stats     dishes per country, ingredients, pictures
// Reads three files of dictionary/starter/ (formats: their headers and dictionary/README.md
// "Starter meals"):
//   meals.txt        per country the typical family dishes, in the app's four languages
//   ingredients.txt  the ingredient inventory: each ingredient once, with its names and category
//   recipes.txt      per dish its tags and the ingredients to buy, with amounts for four servings
// and writes app/assets/matching/starter_meals.json, from which the meal editor offers a family
// the typical dishes of its country before it has a history of its own. Each dish gets the
// picture the meal dictionary (dictionary/meals.txt) gives its name, else one for its tags.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { TAGS, normalize, parseSource, renderDomain } from './dictionary.mjs';
import { KINDS } from './starter.mjs';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const SOURCE = 'dictionary/starter/meals.txt';
export const sourceFile = path.join(root, SOURCE);
export const ingredientsFile = path.join(root, 'dictionary/starter/ingredients.txt');
export const recipesFile = path.join(root, 'dictionary/starter/recipes.txt');
export const outputFile = path.join(root, 'app/assets/matching/starter_meals.json');

// The languages the app ships (NFR-14). Every country has every one of them.
export const LANGUAGES = ['de', 'en', 'fr', 'es'];
// What "a baseline" means: no country with fewer dishes.
export const MIN_DISHES = 50;
// A dish is a chip in the editor and a cell of the week grid.
export const MAX_NAME_LENGTH = 40;

// Parses the source into [{ country, line, names: { de: [...], en: [...], fr: [...], es: [...] } }]
// and validates it. Throws with every problem found, each with `file:line`.
export function parseMeals(text, file = SOURCE) {
  const countries = [];
  const problems = [];
  const fail = (line, message) => problems.push(`${file}:${line}: ${message}`);
  let current = null;
  text.split(/\r?\n/).forEach((raw, index) => {
    const line = index + 1;
    const body = raw.replace(/(^|\s)#.*$/, '').trim();
    if (body === '') return;
    let m = body.match(/^\[([A-Z]{2})\]$/);
    if (m) {
      if (countries.some((c) => c.country === m[1])) fail(line, `duplicate country "${m[1]}"`);
      current = { country: m[1], line, names: {}, lines: {} };
      countries.push(current);
      return;
    }
    m = body.match(/^([a-z]{2})\s*:(.*)$/);
    if (!m) return fail(line, `not a country or a language line: "${body}"`);
    const [, tag, rest] = m;
    if (current === null) return fail(line, 'a language line before the first [country]');
    if (!LANGUAGES.includes(tag)) return fail(line, `unknown language "${tag}" (${LANGUAGES.join(', ')})`);
    if (tag in current.names) return fail(line, `[${current.country}] has "${tag}" twice`);
    const names = rest.split(',').map((n) => n.trim().replace(/\s+/g, ' '));
    const seen = new Map();
    names.forEach((name, i) => {
      const key = normalize(name);
      if (key === '') fail(line, `[${current.country}] ${tag}: name ${i + 1} is empty`);
      else if (seen.has(key)) fail(line, `[${current.country}] ${tag}: "${name}" appears twice (as "${seen.get(key)}")`);
      else seen.set(key, name);
      if ([...name].length > MAX_NAME_LENGTH) {
        fail(line, `[${current.country}] ${tag}: "${name}" is longer than ${MAX_NAME_LENGTH} characters`);
      }
    });
    current.names[tag] = names;
    current.lines[tag] = line;
  });
  for (const c of countries) {
    for (const tag of LANGUAGES) {
      if (!(tag in c.names)) fail(c.line, `[${c.country}] has no "${tag}" line`);
      else if (c.names[tag].length < MIN_DISHES) {
        fail(c.lines[tag], `[${c.country}] ${tag}: ${c.names[tag].length} dishes, at least ${MIN_DISHES} are needed`);
      }
    }
    // The same dish at the same place in every language: the lists must be equally long.
    const counts = new Set(LANGUAGES.filter((t) => t in c.names).map((t) => c.names[t].length));
    if (counts.size > 1) {
      fail(c.line, `[${c.country}] the languages differ in length: ${LANGUAGES.map((t) => `${t} ${c.names[t]?.length ?? 0}`).join(', ')}`);
    }
  }
  if (countries.length === 0) fail(1, 'no country');
  if (problems.length > 0) throw new Error(problems.join('\n'));
  return countries.map(({ country, line, names }) => ({ country, line, names }));
}

// What a dish is made with, for the filter: exactly one per dish.
export const DIETS = ['meat', 'poultry', 'fish', 'vegetarian', 'vegan'];
// What kind of dish it is: any number per dish.
export const DISH_KINDS = ['pasta', 'rice', 'potato', 'bread', 'soup', 'salad', 'oven', 'sweet', 'cold', 'quick', 'kids', 'festive'];
// The units of an amount. `pc` is a count ("2 onions").
export const UNITS = ['g', 'ml', 'pc', 'tbsp', 'tsp', 'can', 'clove', 'bunch', 'slice', 'pack'];
// Where an ingredient is found in the shop: the supermarket's seeded categories.
export const INGREDIENT_CATEGORIES = KINDS.supermarket;
const REGIONAL = ['de-CH', 'de-AT'];

// Parses the inventory into [{ key, category, line, names: { de, en, fr, es, 'de-CH'?, 'de-AT'? } }].
//   minced_beef -> meat_fish
//     de: Rinderhackfleisch
//     de-CH: Rindshackfleisch
//     en: minced beef
export function parseIngredients(text, file = 'dictionary/starter/ingredients.txt') {
  const items = [];
  const problems = [];
  const fail = (line, message) => problems.push(`${file}:${line}: ${message}`);
  let current = null;
  text.split(/\r?\n/).forEach((raw, index) => {
    const line = index + 1;
    const body = raw.replace(/(^|\s)#.*$/, '').trim();
    if (body === '') return;
    let m = body.match(/^([a-z][a-z0-9_]*)\s*->\s*([a-z_]+)$/);
    if (m) {
      if (items.some((i) => i.key === m[1])) fail(line, `duplicate ingredient "${m[1]}"`);
      if (!INGREDIENT_CATEGORIES.includes(m[2])) fail(line, `unknown category "${m[2]}" (${INGREDIENT_CATEGORIES.join(', ')})`);
      current = { key: m[1], category: m[2], line, names: {} };
      items.push(current);
      return;
    }
    m = body.match(/^([a-z]{2}(?:-[A-Z]{2})?)\s*:\s*(.+)$/);
    if (!m) return fail(line, `not an ingredient or a name line: "${body}"`);
    if (current === null) return fail(line, 'a name line before the first ingredient');
    const [, tag, name] = m;
    if (!TAGS.includes(tag)) return fail(line, `unknown tag "${tag}" (${TAGS.join(', ')})`);
    if (tag in current.names) return fail(line, `"${current.key}" has "${tag}" twice`);
    if (/[,;|]/.test(name)) fail(line, `"${name}" holds a separator`);
    if ([...name].length > MAX_NAME_LENGTH) fail(line, `"${name}" is longer than ${MAX_NAME_LENGTH} characters`);
    current.names[tag] = name.replace(/\s+/g, ' ');
  });
  const seen = Object.fromEntries(TAGS.map((t) => [t, new Map()]));
  for (const item of items) {
    for (const tag of LANGUAGES) if (!(tag in item.names)) fail(item.line, `"${item.key}" has no "${tag}" name`);
    for (const tag of REGIONAL) {
      if (item.names[tag] !== undefined && item.names[tag] === item.names.de) fail(item.line, `"${item.key}": ${tag} repeats the de name`);
    }
    // One name for one thing: two entries a family could not tell apart are one entry.
    for (const tag of TAGS) {
      const name = item.names[tag] ?? (REGIONAL.includes(tag) ? item.names.de : undefined);
      if (name === undefined) continue;
      const other = seen[tag].get(normalize(name));
      if (other !== undefined) fail(item.line, `${tag}: "${name}" names both "${other}" and "${item.key}"`);
      else seen[tag].set(normalize(name), item.key);
    }
  }
  if (problems.length > 0) throw new Error(problems.join('\n'));
  return items;
}

// Parses the recipes into { country: [{ line, name, diet, kinds, ingredients: [{ key, amount, unit }] }] }
// and checks them against the dishes and the inventory.
//   [DE]
//   01 | Spaghetti bolognese | meat, pasta | spaghetti: 400 g; minced_beef: 500 g
export function parseRecipes(text, countries, ingredients, file = 'dictionary/starter/recipes.txt') {
  const known = new Set(ingredients.map((i) => i.key));
  const byCountry = {};
  const problems = [];
  const fail = (line, message) => problems.push(`${file}:${line}: ${message}`);
  let current = null;
  let code = null;
  text.split(/\r?\n/).forEach((raw, index) => {
    const line = index + 1;
    const body = raw.replace(/(^|\s)#.*$/, '').trim();
    if (body === '') return;
    const m = body.match(/^\[([A-Z]{2})\]$/);
    if (m) {
      if (m[1] in byCountry) fail(line, `duplicate country "${m[1]}"`);
      code = m[1];
      current = byCountry[code] = [];
      return;
    }
    if (current === null) return fail(line, 'a dish before the first [country]');
    const fields = body.split('|').map((f) => f.trim());
    if (fields.length !== 4) return fail(line, 'a dish line has four fields: number | name | tags | ingredients');
    const [number, name, tagList, list] = fields;
    if (Number(number) !== current.length + 1) fail(line, `[${code}] dish ${current.length + 1} is numbered ${number}`);
    const expected = countries.find((c) => c.country === code)?.names.en[current.length];
    if (expected === undefined) fail(line, `[${code}] has no dish ${current.length + 1} in meals.txt`);
    else if (normalize(expected) !== normalize(name)) fail(line, `[${code}] dish ${number} is "${expected}" in meals.txt, not "${name}"`);
    const tags = tagList.split(',').map((t) => t.trim()).filter((t) => t !== '');
    const diets = tags.filter((t) => DIETS.includes(t));
    const kinds = tags.filter((t) => DISH_KINDS.includes(t));
    for (const t of tags) if (!DIETS.includes(t) && !DISH_KINDS.includes(t)) fail(line, `unknown tag "${t}"`);
    if (diets.length !== 1) fail(line, `exactly one of ${DIETS.join(', ')} is needed, found ${diets.length}`);
    if (new Set(tags).size !== tags.length) fail(line, 'a tag twice');
    const parsed = [];
    for (const part of list.split(';').map((p) => p.trim()).filter((p) => p !== '')) {
      const pm = part.match(/^([a-z][a-z0-9_]*)\s*:\s*(\d+(?:\.\d+)?)\s+([a-z]+)$/);
      if (!pm) {
        fail(line, `not "ingredient: amount unit": "${part}"`);
        continue;
      }
      const [, key, amount, unit] = pm;
      if (!known.has(key)) fail(line, `"${key}" is not in ingredients.txt`);
      if (!UNITS.includes(unit)) fail(line, `unknown unit "${unit}" (${UNITS.join(', ')})`);
      if (Number(amount) <= 0) fail(line, `"${key}" has no amount`);
      if (parsed.some((p) => p.key === key)) fail(line, `"${key}" twice`);
      parsed.push({ key, amount: Number(amount), unit });
    }
    if (parsed.length < 2 || parsed.length > 10) fail(line, `${parsed.length} ingredients; a dish has 2 to 10`);
    current.push({ line, name, diet: diets[0], kinds, ingredients: parsed });
  });
  for (const c of countries) {
    const have = byCountry[c.country]?.length ?? 0;
    if (have !== c.names.en.length) fail(1, `[${c.country}] has ${c.names.en.length} dishes in meals.txt and ${have} here`);
  }
  for (const key of Object.keys(byCountry)) {
    if (!countries.some((c) => c.country === key)) fail(1, `[${key}] is not a country of meals.txt`);
  }
  if (problems.length > 0) throw new Error(problems.join('\n'));
  return byCountry;
}

// normalised word -> picture key, from the meal dictionary.
export function loadMealWords(file = path.join(root, 'dictionary/meals.txt')) {
  const blocks = parseSource(fs.readFileSync(file, 'utf8'), 'meals', 'dictionary/meals.txt');
  const map = new Map();
  for (const entry of renderDomain(blocks, 'meals', 'dictionary/meals.txt').entries) {
    if (entry.key.startsWith('@')) continue;
    for (const word of entry.words) map.set(word, entry.key);
  }
  return map;
}

// The picture of a tag, when no word of the dish's name is known. In order: the first hit counts.
const TAG_PICTURES = [
  ['soup', 'soup'], ['pasta', 'pasta'], ['salad', 'salad'], ['fish', 'fish'], ['poultry', 'chicken'], ['meat', 'meat'],
  ['rice', 'rice'], ['potato', 'potato'], ['bread', 'sandwich'], ['sweet', 'pancakes'],
];
// A dish is named by what it is, then by what comes with it: "Schnitzel mit Pommes" is a
// schnitzel. Only the words before the first of these name the dish.
const CONNECTORS = new Set(['mit', 'und', 'in', 'vom', 'aus', 'auf', 'with', 'and', 'on', 'et', 'avec', 'au', 'aux', 'a', 'en', 'sur', 'con', 'y', 'de', 'al']);

// The picture of a dish: its whole name in any language, then the first word of its main part
// the meal dictionary knows, then the longest known word (4 letters or more) such a word ends
// with, then its tags.
export function pictureFor(names, tags, words) {
  const all = names.map(normalize).filter((n) => n !== '');
  for (const name of all) if (words.has(name)) return words.get(name);
  const mains = all.map((name) => {
    const parts = name.split(' ');
    const cut = parts.findIndex((w, i) => i > 0 && CONNECTORS.has(w));
    return cut < 0 ? parts : parts.slice(0, cut);
  });
  for (const main of mains) {
    for (const word of main) if (words.has(word)) return words.get(word);
  }
  for (const main of mains) {
    for (const word of main) {
      let best = null;
      for (const known of words.keys()) {
        if (known.length >= 4 && !known.includes(' ') && word.endsWith(known) && (best === null || known.length > best.length)) best = known;
      }
      if (best !== null) return words.get(best);
    }
  }
  for (const [tag, picture] of TAG_PICTURES) if (tags.includes(tag)) return picture;
  return 'vegetables';
}

export function render(countries, ingredients, recipes, words) {
  const out = {
    version: 2,
    source: 'dictionary/starter/{meals,ingredients,recipes}.txt, rendered by scripts/starter-meals.mjs',
    ingredients: Object.fromEntries(ingredients.map((i) => [i.key, { category: i.category, names: i.names }])),
    countries: {},
  };
  for (const c of countries) {
    out.countries[c.country] = {
      names: Object.fromEntries(LANGUAGES.map((tag) => [tag, c.names[tag]])),
      dishes: recipes[c.country].map((r, i) => ({
        diet: r.diet,
        kinds: r.kinds,
        icon: pictureFor(LANGUAGES.map((tag) => c.names[tag][i]), [r.diet, ...r.kinds], words),
        ingredients: r.ingredients.map((g) => [g.key, g.amount, g.unit]),
      })),
    };
  }
  return out;
}

// One line per language, per dish and per ingredient: small, and a change shows as its line.
export function renderJson(json) {
  const lines = ['{', ` "version": ${json.version},`, ` "source": ${JSON.stringify(json.source)},`, ' "ingredients": {'];
  const keys = Object.keys(json.ingredients);
  keys.forEach((key, i) => lines.push(`  ${JSON.stringify(key)}: ${JSON.stringify(json.ingredients[key])}${i < keys.length - 1 ? ',' : ''}`));
  lines.push(' },', ' "countries": {');
  const codes = Object.keys(json.countries);
  codes.forEach((code, ci) => {
    const c = json.countries[code];
    lines.push(`  ${JSON.stringify(code)}: {`, '   "names": {');
    const tags = Object.keys(c.names);
    tags.forEach((tag, ti) => lines.push(`    ${JSON.stringify(tag)}: ${JSON.stringify(c.names[tag])}${ti < tags.length - 1 ? ',' : ''}`));
    lines.push('   },', '   "dishes": [');
    c.dishes.forEach((d, di) => lines.push(`    ${JSON.stringify(d)}${di < c.dishes.length - 1 ? ',' : ''}`));
    lines.push('   ]', `  }${ci < codes.length - 1 ? ',' : ''}`);
  });
  lines.push(' }', '}');
  return `${lines.join('\n')}\n`;
}

export function load({ source = sourceFile, ingredientsSource = ingredientsFile, recipesSource = recipesFile } = {}) {
  const countries = parseMeals(fs.readFileSync(source, 'utf8'));
  const ingredients = parseIngredients(fs.readFileSync(ingredientsSource, 'utf8'));
  const recipes = parseRecipes(fs.readFileSync(recipesSource, 'utf8'), countries, ingredients);
  return { countries, ingredients, recipes, json: render(countries, ingredients, recipes, loadMealWords()) };
}

export function stats({ countries, ingredients, recipes, json }) {
  const used = new Set(Object.values(recipes).flat().flatMap((r) => r.ingredients.map((g) => g.key)));
  const unused = ingredients.filter((i) => !used.has(i.key)).map((i) => i.key);
  const lines = countries.map((c) => {
    const diets = DIETS.map((d) => `${d} ${recipes[c.country].filter((r) => r.diet === d).length}`).join(', ');
    return `${c.country}: ${c.names.de.length} dishes (${diets})`;
  });
  lines.push(`ingredients: ${ingredients.length}${unused.length > 0 ? `, not used by a dish: ${unused.join(', ')}` : ''}`);
  const pictures = {};
  for (const c of Object.values(json.countries)) for (const d of c.dishes) pictures[d.icon] = (pictures[d.icon] ?? 0) + 1;
  lines.push(`pictures: ${Object.entries(pictures).sort((a, b) => b[1] - a[1]).map(([k, n]) => `${k} ${n}`).join(', ')}`);
  return lines.join('\n');
}

function main(argv) {
  const command = argv[0];
  if (!['build', 'check', 'stats'].includes(command)) {
    console.error('usage: node scripts/starter-meals.mjs build | check | stats');
    return 1;
  }
  let loaded;
  try {
    loaded = load();
  } catch (e) {
    console.error(e.message);
    return 1;
  }
  const text = renderJson(loaded.json);
  if (command === 'build') {
    fs.mkdirSync(path.dirname(outputFile), { recursive: true });
    fs.writeFileSync(outputFile, text);
  } else if (command === 'check') {
    const committed = fs.existsSync(outputFile) ? fs.readFileSync(outputFile, 'utf8') : null;
    if (committed !== text) {
      console.error('app/assets/matching/starter_meals.json is stale; run: node scripts/starter-meals.mjs build');
      return 1;
    }
    console.log('starter_meals.json is up to date');
  }
  console.log(stats(loaded));
  return 0;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  process.exitCode = main(process.argv.slice(2));
}
