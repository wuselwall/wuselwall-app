// The boundaries between features (ADR-024): no new import across them, a module reaches
// another only through its public file, and the allow-list of old ones stays empty
// (emptied 2026-11-30). No third-party dependencies.
import assert from 'node:assert/strict';
import { existsSync, readdirSync } from 'node:fs';
import { test } from 'node:test';
import { compare, imports, libFiles, owners, publicFile, readAllowed, readMap, violations } from './module-boundaries.mjs';

const map = readMap();

test('every feature folder is core or belongs to exactly one module', () => {
  const owner = owners(map);
  const folders = readdirSync(new URL('../app/lib/features', import.meta.url), { withFileTypes: true })
    .filter((entry) => entry.isDirectory()).map((entry) => entry.name);
  for (const folder of folders) assert.ok(owner.has(folder), `features/${folder} is missing in scripts/module-boundaries.json`);
  for (const folder of owner.keys()) assert.ok(folders.includes(folder), `features/${folder} is in the map but not in the app`);
});

test('a module requires and uses only modules that exist, and never itself', () => {
  for (const [id, module] of Object.entries(map.modules)) {
    for (const other of [...module.requires, ...module.uses]) {
      assert.ok(map.modules[other], `${id} names the unknown module ${other}`);
      assert.notEqual(other, id);
    }
  }
});

test('requires has no cycle', () => {
  const visit = (id, path) => {
    assert.ok(!path.includes(id), `cycle: ${[...path, id].join(' -> ')}`);
    for (const other of map.modules[id].requires) visit(other, [...path, id]);
  };
  for (const id of Object.keys(map.modules)) visit(id, []);
});

test('imports are read from package and relative URIs', () => {
  assert.deepEqual(
    imports('features/meals/ui/a.dart', [
      "import 'dart:async';",
      "import 'package:flutter/material.dart';",
      "import 'package:wuselwall/features/shopping/domain/item.dart';",
      "import '../domain/meal.dart';",
      "export '../../tasks/ui/b.dart' show B;",
    ].join('\n')),
    ['features/shopping/domain/item.dart', 'features/meals/domain/meal.dart', 'features/tasks/ui/b.dart'],
  );
});

test('the rules', () => {
  const rules = {
    core: ['identity', 'today'],
    modules: {
      tasks: { folders: ['tasks'], requires: [], uses: [] },
      shopping: { folders: ['shopping'], requires: [], uses: [] },
      meals: { folders: ['meals', 'recipes'], requires: [], uses: ['shopping'] },
    },
  };
  const from = (file, target) => violations({ [file]: `import 'package:wuselwall/${target}';` }, rules);
  // Allowed: a module into core, into itself (also across its folders) and into the public
  // file of what it uses.
  assert.deepEqual(from('features/tasks/ui/a.dart', 'features/identity/x.dart'), []);
  assert.deepEqual(from('features/meals/ui/a.dart', 'features/recipes/x.dart'), []);
  assert.deepEqual(from('features/meals/ui/a.dart', 'features/shopping/shopping.dart'), []);
  assert.deepEqual(from('features/today/ui/a.dart', 'features/identity/x.dart'), []);
  assert.deepEqual(from('app/router.dart', 'features/tasks/x.dart'), []);
  assert.deepEqual(from('demo/demo_overrides.dart', 'features/shopping/ui/x.dart'), []);
  assert.deepEqual(from('features/tasks/ui/a.dart', 'core/ui/x.dart'), []);
  // Refused: a module into a module it does not name, core into a module, core/ into a feature.
  assert.deepEqual(from('features/shopping/ui/a.dart', 'features/meals/x.dart'),
    ['features/shopping/ui/a.dart -> meals: the module shopping names neither requires nor uses for meals']);
  assert.deepEqual(from('features/today/ui/a.dart', 'features/tasks/x.dart'),
    ['features/today/ui/a.dart -> tasks: core imports the module tasks']);
  assert.deepEqual(from('core/ui/a.dart', 'features/identity/x.dart'),
    ['core/ui/a.dart -> identity: core/ imports a feature']);
});

test('a module imports a module it uses only through that module\'s public file', () => {
  const rules = {
    core: ['identity'],
    modules: {
      shopping: { folders: ['shopping'], requires: [], uses: [] },
      meals: { folders: ['meals', 'recipes'], requires: ['shopping'], uses: [] },
      rituals: { folders: ['rituals'], requires: [], uses: ['meals'] },
    },
  };
  const check = (file, source) => violations({ [file]: source }, rules);
  // The public file: features/<folder>/<id>.dart, by package or relative URI, in any of the
  // module's folders, whether the module is required or used.
  assert.deepEqual(check('features/rituals/ui/a.dart', "import 'package:wuselwall/features/meals/meals.dart';"), []);
  assert.deepEqual(check('features/rituals/ui/a.dart', "import '../../meals/meals.dart';"), []);
  assert.deepEqual(check('features/rituals/ui/a.dart', "import 'package:wuselwall/features/recipes/meals.dart';"), []);
  assert.deepEqual(check('features/meals/ui/a.dart', "import 'package:wuselwall/features/shopping/shopping.dart';"), []);
  // Any other file of the module is refused, imported or exported, and says which file to use.
  assert.deepEqual(check('features/rituals/ui/a.dart', "import 'package:wuselwall/features/meals/application/p.dart';"), [
    'features/rituals/ui/a.dart -> meals: the module rituals imports features/meals/application/p.dart of the module ' +
      'meals; import only its public file features/meals/meals.dart',
  ]);
  assert.deepEqual(check('features/rituals/ui/a.dart', "export '../../recipes/domain/r.dart' show R;"), [
    'features/rituals/ui/a.dart -> recipes: the module rituals imports features/recipes/domain/r.dart of the module ' +
      'meals; import only its public file features/recipes/meals.dart',
  ]);
  assert.deepEqual(check('features/meals/ui/a.dart', "import 'package:wuselwall/features/shopping/data/repo.dart';"), [
    'features/meals/ui/a.dart -> shopping: the module meals imports features/shopping/data/repo.dart of the module ' +
      'shopping; import only its public file features/shopping/shopping.dart',
  ]);
  // A file named like a public file in the wrong place is not one.
  assert.equal(check('features/rituals/ui/a.dart', "import 'package:wuselwall/features/meals/ui/meals.dart';").length, 1);
  assert.equal(check('features/rituals/ui/a.dart', "import 'package:wuselwall/features/meals/rituals.dart';").length, 1);
  // A module it does not name stays refused, public file or not.
  assert.deepEqual(check('features/shopping/ui/a.dart', "import 'package:wuselwall/features/meals/meals.dart';"),
    ['features/shopping/ui/a.dart -> meals: the module shopping names neither requires nor uses for meals']);
  // Core imports no module, not even its public file.
  assert.deepEqual(check('features/identity/ui/a.dart', "import 'package:wuselwall/features/meals/meals.dart';"),
    ['features/identity/ui/a.dart -> meals: core imports the module meals']);
});

test('every module has its public file', () => {
  for (const [id, module] of Object.entries(map.modules)) {
    assert.ok(
      module.folders.some((folder) => existsSync(new URL(`../app/lib/${publicFile(folder, id)}`, import.meta.url))),
      `the module ${id} has no public file app/lib/${publicFile(module.folders[0], id)} (ADR-024)`,
    );
  }
});

test('the allow-list is compared both ways', () => {
  assert.deepEqual(compare(['a', 'b'], ['b', 'c']), { added: ['a'], gone: ['c'] });
});

test('no new violation in app/lib, and none on the allow-list that is already fixed', () => {
  const current = violations(libFiles(), map);
  const allowed = readAllowed();
  const { added, gone } = compare(current, allowed);
  assert.deepEqual(added, [], 'new imports across a module boundary (ADR-024): use the other module\'s contract or an event, or move the shared code to core');
  assert.deepEqual(gone, [], 'fixed violations still on the allow-list: run node scripts/module-boundaries.mjs --write');
  console.log(`module boundaries: ${allowed.length} allowed violations left`);
});

test('the allow-list is empty and stays empty', () => {
  assert.deepEqual(readAllowed(), [],
    'scripts/module-boundaries.allow.json must stay empty (ADR-024): a shell that needs a module\'s part declares a slot ' +
    '(features/<shell>/application/<shell>_slots.dart) that the module fills; two modules meet through a contract or an event. ' +
    'Never add a line to the allow-list.');
});
