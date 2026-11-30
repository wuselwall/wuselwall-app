#!/usr/bin/env node
// The boundaries between the app's features (ADR-024). Reads every Dart file under
// app/lib, finds imports that cross a boundary and compares them with the allow-list of
// violations that existed when the rule arrived. A module imports core, itself, and of a
// module it requires or uses only that module's public file (features/<folder>/<id>.dart);
// core imports no module, and lib/core no feature.
//
//   node scripts/module-boundaries.mjs          print the violations and the list's size
//   node scripts/module-boundaries.mjs --write  rewrite the allow-list from the code
//
// No third-party dependencies.
import { readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { dirname, join, posix, relative, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
export const mapPath = join(root, 'scripts/module-boundaries.json');
export const allowPath = join(root, 'scripts/module-boundaries.allow.json');

export const readMap = () => JSON.parse(readFileSync(mapPath, 'utf8'));
export const readAllowed = () => JSON.parse(readFileSync(allowPath, 'utf8')).violations;

/** folder of app/lib/features → 'core' or the id of its module. */
export function owners(map) {
  const owner = new Map(map.core.map((folder) => [folder, 'core']));
  for (const [id, module] of Object.entries(map.modules)) {
    for (const folder of module.folders) {
      if (owner.has(folder)) throw new Error(`features/${folder} is listed twice`);
      owner.set(folder, id);
    }
  }
  return owner;
}

/** The files a Dart source imports or exports, as paths below lib/ (others are dropped). */
export function imports(file, source) {
  const found = [];
  for (const match of source.matchAll(/^\s*(?:import|export)\s+['"]([^'"]+)['"]/gm)) {
    const uri = match[1];
    if (uri.startsWith('package:wuselwall/')) found.push(uri.slice('package:wuselwall/'.length));
    else if (!uri.includes(':')) found.push(posix.normalize(posix.join(posix.dirname(file), uri)));
  }
  return found;
}

const featureOf = (path) => path.match(/^features\/([^/]+)\//)?.[1];

/**
 * The one file of a module that another module may import (ADR-024): features/<folder>/<id>.dart,
 * in the module's folder, exporting what the modules that use it need.
 */
export const publicFile = (folder, id) => `features/${folder}/${id}.dart`;

/**
 * The boundary violations of a set of files ({ path below lib/: source }), each as
 * "<file> -> <feature folder>: <reason>", sorted.
 */
export function violations(files, map) {
  const owner = owners(map);
  const found = new Set();
  for (const [file, source] of Object.entries(files)) {
    const fromFolder = featureOf(file);
    const from = fromFolder ? owner.get(fromFolder) : file.startsWith('core/') ? 'lib/core' : null;
    if (!from) continue; // app/, l10n/ and the entry points may name every feature
    for (const target of imports(file, source)) {
      const toFolder = featureOf(target);
      if (!toFolder || toFolder === fromFolder) continue;
      const to = owner.get(toFolder);
      let reason;
      if (from === 'lib/core') reason = 'core/ imports a feature';
      else if (to === 'core' || to === from || to === undefined) continue;
      else if (from === 'core') reason = `core imports the module ${to}`;
      else {
        const module = map.modules[from];
        if (!module.requires.includes(to) && !module.uses.includes(to)) {
          reason = `the module ${from} names neither requires nor uses for ${to}`;
        } else if (target === publicFile(toFolder, to)) continue;
        else reason = `the module ${from} imports ${target} of the module ${to}; import only its public file ${publicFile(toFolder, to)}`;
      }
      found.add(`${file} -> ${toFolder}: ${reason}`);
    }
  }
  return [...found].sort();
}

/** Every Dart file below app/lib as { path below lib/: source }. */
export function libFiles(lib = join(root, 'app/lib')) {
  const files = {};
  const walk = (dir) => {
    for (const entry of readdirSync(dir, { withFileTypes: true })) {
      const path = join(dir, entry.name);
      if (entry.isDirectory()) walk(path);
      else if (entry.name.endsWith('.dart')) files[relative(lib, path).split(sep).join('/')] = readFileSync(path, 'utf8');
    }
  };
  walk(lib);
  return files;
}

/** What differs between the code and the allow-list. Both must be empty. */
export function compare(current, allowed) {
  const now = new Set(current);
  const listed = new Set(allowed);
  return {
    added: current.filter((violation) => !listed.has(violation)),
    gone: allowed.filter((violation) => !now.has(violation)),
  };
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  const current = violations(libFiles(), readMap());
  if (process.argv.includes('--write')) {
    writeFileSync(allowPath, `${JSON.stringify({
      comment: 'Boundary violations that existed when ADR-024 arrived, all fixed by 2026-11-30. This list stays empty (module-boundaries.test.mjs): use a slot or a contract instead, never add a line.',
      violations: current,
    }, null, 2)}\n`);
    console.log(`wrote ${current.length} violations`);
  } else {
    const { added, gone } = compare(current, readAllowed());
    for (const violation of added) console.log(`new: ${violation}`);
    for (const violation of gone) console.log(`fixed, remove from the allow-list: ${violation}`);
    console.log(`${current.length} violations in the code, ${readAllowed().length} allowed`);
    process.exitCode = added.length || gone.length ? 1 : 0;
  }
}
