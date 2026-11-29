#!/usr/bin/env node
// Renders the starter meals (issue #321) from their human-written source:
//   node scripts/starter-meals.mjs build     (from the repo root)
//   node scripts/starter-meals.mjs check     exits 1 if the committed JSON is stale or the source invalid
//   node scripts/starter-meals.mjs stats     dishes per country
// Reads dictionary/starter/meals.txt (format: see its header and dictionary/README.md "Starter meals")
// and writes app/assets/matching/starter_meals.json, from which the meal editor offers a family
// the typical dishes of its country before it has a history of its own.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { normalize } from './dictionary.mjs';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const SOURCE = 'dictionary/starter/meals.txt';
export const sourceFile = path.join(root, SOURCE);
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

export function render(countries) {
  const out = { version: 1, source: `${SOURCE}, rendered by scripts/starter-meals.mjs`, countries: {} };
  for (const c of countries) {
    out.countries[c.country] = Object.fromEntries(LANGUAGES.map((tag) => [tag, c.names[tag]]));
  }
  return out;
}

// One language per line keeps the committed file small; the source is where a change is read.
export function renderJson(json) {
  const lines = ['{', ` "version": ${json.version},`, ` "source": ${JSON.stringify(json.source)},`, ' "countries": {'];
  const codes = Object.keys(json.countries);
  codes.forEach((code, ci) => {
    lines.push(`  ${JSON.stringify(code)}: {`);
    const tags = Object.keys(json.countries[code]);
    tags.forEach((tag, ti) => {
      lines.push(`   ${JSON.stringify(tag)}: ${JSON.stringify(json.countries[code][tag])}${ti < tags.length - 1 ? ',' : ''}`);
    });
    lines.push(`  }${ci < codes.length - 1 ? ',' : ''}`);
  });
  lines.push(' }', '}');
  return `${lines.join('\n')}\n`;
}

export function load({ source = sourceFile } = {}) {
  const countries = parseMeals(fs.readFileSync(source, 'utf8'));
  return { countries, json: render(countries) };
}

export function stats({ countries }) {
  return countries.map((c) => `${c.country}: ${c.names.de.length} dishes`).join('\n');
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
