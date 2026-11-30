// The Edge Functions called without a user JWT are named in two places that must agree:
// supabase/config.toml ([functions.<name>] verify_jwt = false, read by `supabase functions
// deploy` and so by a hosted project's gateway) and the compose stack's router
// (NO_USER_FUNCTIONS in infra/supabase/volumes/functions/main/index.ts). A name missing
// from config.toml is answered 401 on a hosted project before the function runs: the daily
// purge was, until 2026-10-25. No third-party dependencies.
import assert from 'node:assert/strict';
import { existsSync, readdirSync, readFileSync } from 'node:fs';
import { test } from 'node:test';

const read = (path) => readFileSync(new URL(`../${path}`, import.meta.url), 'utf8');

/** The functions config.toml deploys with verify_jwt = false. */
export function configNoUserFunctions(toml = read('supabase/config.toml')) {
  const names = new Set();
  for (const [, name] of toml.matchAll(/^\[functions\.([a-z0-9-]+)\]\s*\n(?:\s*#.*\n)*\s*verify_jwt\s*=\s*false/gm)) {
    names.add(name);
  }
  return names;
}

/** The functions the compose router passes without a user JWT. */
export function routerNoUserFunctions(source = read('infra/supabase/volumes/functions/main/index.ts')) {
  const block = source.match(/NO_USER_FUNCTIONS = new Set\(\[([\s\S]*?)\]\)/)?.[1];
  assert.ok(block, 'the router declares NO_USER_FUNCTIONS');
  return new Set([...block.matchAll(/'([a-z0-9-]+)'/g)].map((m) => m[1]));
}

/** The functions infra/jobs/schedule.sql calls with the cron secret. */
export function scheduledFunctions(sql = read('infra/jobs/schedule.sql')) {
  return new Set([...sql.matchAll(/:'functions_url' \|\| '\/([a-z0-9-]+)'/g)].map((m) => m[1]));
}

/** Every job infra/jobs/schedule.sql schedules: name -> [cron expression, command]. */
export function scheduledJobs(sql = read('infra/jobs/schedule.sql')) {
  return new Map([...sql.matchAll(/cron\.schedule\('(wuselwall-[a-z0-9-]+)', '([^']+)', ([\s\S]*?)\);\n/g)]
    .map((m) => [m[1], [m[2], m[3]]]));
}

test('config.toml and the compose router agree on the functions called without a user', () => {
  const config = [...configNoUserFunctions()].sort();
  const router = [...routerNoUserFunctions()].sort();
  assert.ok(config.length >= 8, `config.toml lists the no-user functions (${config.length})`);
  assert.deepEqual(config, router);
});

test('every scheduled job is callable without a user, on either kind of server', () => {
  const jobs = scheduledFunctions();
  assert.equal(jobs.size, 4, 'four scheduled jobs');
  const config = configNoUserFunctions();
  for (const name of jobs) assert.ok(config.has(name), `${name}: verify_jwt = false in config.toml`);
});

test('five jobs: four call a function, pocket money calls the database', () => {
  const jobs = scheduledJobs();
  assert.deepEqual(Object.fromEntries([...jobs].map(([name, [cron]]) => [name, cron])), {
    'wuselwall-tasks-nightly': '0 1 * * *',
    'wuselwall-holidays-sync': '0 3 * * 1',
    'wuselwall-calendar-import': '0 * * * *',
    'wuselwall-household-purge': '0 2 * * *',
    'wuselwall-pocket-money': '30 0 * * *',
  });
  // The allowance job has no Edge Function and no secret: it runs a function of the
  // migrations as the database's owner.
  const [, command] = jobs.get('wuselwall-pocket-money');
  assert.equal(command, '$job$select app.pocket_money_book_due()$job$');
  assert.doesNotMatch(command, /functions_url|cron_secret/);
  const migrations = readdirSync(new URL('../supabase/migrations/', import.meta.url))
    .map((f) => read(`supabase/migrations/${f}`)).join('\n');
  assert.match(migrations, /create function app\.pocket_money_book_due\(p_today date default null\)/);
});

test('the hosted deployment expects as many jobs as schedule.sql schedules', () => {
  const n = scheduledJobs().size;
  const workflow = read('.github/workflows/deploy-supabase.yml');
  assert.match(workflow, new RegExp(`\\[ "\\$jobs" = ${n} \\]`));
});

test('a server that runs its jobs from the host has a script for each', () => {
  for (const name of scheduledJobs().keys()) {
    const script = name.replace(/^wuselwall-/, '');
    assert.ok(existsSync(new URL(`../infra/cron/${script}.sh`, import.meta.url)), `infra/cron/${script}.sh`);
  }
  assert.match(read('infra/cron/pocket-money.sh'), /\/rest\/v1\/rpc\/pocket_money_nightly/);
});

test('every function named this way exists', () => {
  for (const name of new Set([...configNoUserFunctions(), ...routerNoUserFunctions()])) {
    assert.ok(existsSync(new URL(`../supabase/functions/${name}/index.ts`, import.meta.url)), name);
  }
});

test('the parsers read the shapes the files use', () => {
  assert.deepEqual([...configNoUserFunctions(
    '[functions.a]\nverify_jwt = false\n\n# note\n[functions.b]\n# why\nverify_jwt = false\n\n[functions.c]\nverify_jwt = true\n',
  )], ['a', 'b']);
  assert.deepEqual([...routerNoUserFunctions("const NO_USER_FUNCTIONS = new Set([\n  'a', 'b',\n  'c-d',\n])")], ['a', 'b', 'c-d']);
  assert.deepEqual([...scheduledFunctions("$$, :'functions_url' || '/x-y', :'cron_secret'));")], ['x-y']);
  assert.deepEqual([...scheduledJobs("select cron.schedule('wuselwall-a', '1 2 * * *', $job$select 1$job$);\n")],
    [['wuselwall-a', ['1 2 * * *', '$job$select 1$job$']]]);
});
