import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import { LANGUAGES, MIN_DISHES, load, parseMeals, render, renderJson } from './starter-meals.mjs';

const root = new URL('../', import.meta.url);
const read = (file) => readFileSync(new URL(file, root), 'utf8');

const list = (prefix, n = MIN_DISHES) => Array.from({ length: n }, (_, i) => `${prefix} ${i + 1}`).join(', ');
const country = (code, n = MIN_DISHES) =>
  `[${code}]\n${LANGUAGES.map((tag) => `  ${tag}: ${list(`${tag} Gericht`, n)}`).join('\n')}\n`;

test('parses countries and their four languages in order', () => {
  const countries = parseMeals(`# a comment\n${country('DE')}\n${country('CH', 52)}`);
  assert.deepEqual(countries.map((c) => c.country), ['DE', 'CH']);
  assert.equal(countries[0].names.de.length, MIN_DISHES);
  assert.equal(countries[1].names.es[51], 'es Gericht 52');
  const json = render(countries);
  assert.deepEqual(Object.keys(json.countries.DE), LANGUAGES);
  assert.deepEqual(JSON.parse(renderJson(json)), json);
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

test('the committed source is valid, covers the home country of every language and is rendered', () => {
  const { countries, json } = load();
  const codes = countries.map((c) => c.country);
  // What the app falls back to without a region (starterMealsCountry in the app).
  for (const home of ['DE', 'GB', 'FR', 'ES']) assert.ok(codes.includes(home), `no [${home}]`);
  assert.equal(read('app/assets/matching/starter_meals.json'), renderJson(json));
});
