// Repository boundary and Pages opt-in regressions; no third-party dependencies.
import assert from 'node:assert/strict';
import { existsSync, lstatSync, readFileSync, readdirSync, readlinkSync } from 'node:fs';
import { test } from 'node:test';

const read = (path) => readFileSync(new URL(`../${path}`, import.meta.url), 'utf8');

test('marketing source and deployment are not app build inputs', () => {
  for (const path of ['website', 'infra/web', 'scripts/remote-web.sh']) {
    assert.equal(existsSync(new URL(`../${path}`, import.meta.url)), false, path);
  }
  const ci = read('.github/workflows/ci.yml');
  assert.doesNotMatch(ci, /^  website:/m);
  assert.doesNotMatch(ci, /website\/package-lock|working-directory: website/);
  const listing = read('scripts/store-listing.mjs');
  assert.doesNotMatch(listing, /website\//);
  assert.ok(existsSync(new URL('../docs/public/logo.svg', import.meta.url)));
});

test('Pages custom domain is built at the root with all four languages retained', () => {
  assert.equal(read('docs/public/CNAME').trim(), 'docs.wuselwall.app');
  const config = read('docs/.vitepress/config.mts');
  assert.match(config, /DOCS_BASE \?\? '\/'/);
  assert.match(config, /hostname: 'https:\/\/docs\.wuselwall\.app'/);
  assert.ok(existsSync(new URL('../docs/index.md', import.meta.url)));
  for (const lang of ['en', 'fr', 'es']) assert.ok(existsSync(new URL(`../docs/${lang}/index.md`, import.meta.url)));
});

test('docs builds are unprivileged; publishing requires main AND explicit opt-in', () => {
  const workflow = read('.github/workflows/docs.yml');
  assert.doesNotMatch(workflow, /DOCS_DEPLOY_|\$\{\{\s*secrets\./);
  assert.match(workflow, /pages: write/);
  assert.match(workflow, /id-token: write/);
  assert.match(workflow, /name: github-pages/);
  const deploy = workflow.split('\n  deploy:\n')[1];
  assert.ok(deploy, 'explicit deploy job');
  const condition = deploy.match(/^    if: (.+)$/m)?.[1];
  assert.equal(condition, "github.ref == 'refs/heads/main' && github.event_name != 'pull_request' && vars.DOCS_PAGES_ENABLED == 'true'");
  assert.match(read('.github/workflows/docs-validation.yml'), /actions\/upload-pages-artifact@[0-9a-f]{40}/);
  assert.match(deploy, /actions\/configure-pages@[0-9a-f]{40}/);
  assert.match(deploy, /actions\/deploy-pages@[0-9a-f]{40}/);
  // Verify the actual condition over PR, non-main, opted-out and opted-in events.
  function allowed(ref, event, enabled) {
    const terms = {
      "github.ref == 'refs/heads/main'": ref === 'refs/heads/main',
      "github.event_name != 'pull_request'": event !== 'pull_request',
      "vars.DOCS_PAGES_ENABLED == 'true'": enabled === 'true',
    };
    return condition.split(' && ').every(term => {
      assert.ok(Object.hasOwn(terms, term));
      return terms[term];
    });
  }
  for (const event of ['push', 'workflow_dispatch', 'pull_request']) {
    for (const ref of ['refs/heads/main', 'refs/heads/feature', 'refs/pull/1/merge']) {
      for (const enabled of ['', 'false', 'true']) {
        assert.equal(allowed(ref, event, enabled), ref === 'refs/heads/main' && event !== 'pull_request' && enabled === 'true');
      }
    }
  }
});

test('only explicit build/service jobs use the self-hosted fleet', () => {
  const dir = new URL('../.github/workflows/', import.meta.url);
  for (const file of readdirSync(dir).filter((name) => /\.ya?ml$/.test(name))) {
    const workflow = readFileSync(new URL(file, dir), 'utf8');
    const runners = [...workflow.matchAll(/^\s+runs-on:\s*(.+)$/gm)];
    assert.ok(runners.length > 0, `${file}: declares job runners`);
    const hostedOnly = ['deploy-supabase.yml', 'docs.yml', 'docs-validation.yml', 'triage.yml', 'release.yml', 'release-checks.yml'];
    for (const [, runner] of runners) {
      if (hostedOnly.includes(file)) assert.match(runner, /^ubuntu-latest$/, `${file}: ${runner}`);
      else if (['ci.yml', 'backend-ci.yml'].includes(file)) assert.match(runner, /^(ubuntu-latest|\[self-hosted, Linux, build\])$/, `${file}: ${runner}`);
      else assert.match(runner, /self-hosted/, `${file}: ${runner}`);
    }
  }
});

test('the reusable backend runner serializes and removes its disposable stack', () => {
  const workflow = read('.github/workflows/backend-ci.yml');
  const backend = workflow.split('\n  backend:\n')[1].split('\n  required:\n')[0];
  assert.match(backend, /group: backend-ci-local-stack/);
  assert.match(backend, /cancel-in-progress: false/);
  // Without a queue, a second pull request's pending backend job cancels the first one's.
  assert.match(backend, /group: backend-ci-local-stack\n\s+cancel-in-progress: false\n\s+queue: max\n/);
  assert.match(backend, /name: Stop the disposable backend\n\s+if: always\(\)/);
  assert.match(backend, /npx --no-install supabase stop --no-backup/);
});

test('pull request screenshots are in no build and no source archive', () => {
  assert.ok(existsSync(new URL('../pr-screenshots/README.md', import.meta.url)));
  for (const path of ['app/pubspec.yaml', 'scripts/build-server-release.sh', 'scripts/deploy-web.sh', 'scripts/store-listing.mjs', 'docs/.vitepress/config.mts', 'docs/tools/screenshots.mjs']) {
    assert.doesNotMatch(read(path), /pr-screenshots/, path);
  }
  assert.match(read('.gitattributes'), /^\/pr-screenshots export-ignore$/m);
});

test('every agent skill has its Claude Code link and its row in AGENTS.md', () => {
  const skills = readdirSync(new URL('../.agents/skills/', import.meta.url));
  assert.ok(skills.length > 0);
  assert.deepEqual(readdirSync(new URL('../.claude/skills/', import.meta.url)).sort(), [...skills].sort());
  for (const name of skills) {
    assert.match(name, /^[a-z0-9]+(-[a-z0-9]+)*$/, name);
    const [, front] = /^---\n([\s\S]*?)\n---\n/.exec(read(`.agents/skills/${name}/SKILL.md`)) ?? [];
    assert.ok(front, `${name}: front matter`);
    assert.equal(/^name: (.+)$/m.exec(front)?.[1], name);
    const description = /^description: (.+)$/m.exec(front)?.[1] ?? '';
    assert.ok(description.length >= 40 && description.length <= 1024, `${name}: description of 40 to 1024 characters`);
    const link = new URL(`../.claude/skills/${name}`, import.meta.url);
    assert.ok(lstatSync(link).isSymbolicLink(), `${name}: .claude/skills/${name} is a link`);
    assert.equal(readlinkSync(link), `../../.agents/skills/${name}`);
    assert.ok(read('AGENTS.md').includes(`(.agents/skills/${name}/SKILL.md)`), `${name}: linked in AGENTS.md`);
  }
});

// Two pull requests that each add a migration can pick the same version; each is green alone
// and the second file then fails on every fresh database (issue #412).
test('every migration has its own version', () => {
  const seen = new Map();
  for (const file of readdirSync(new URL('../supabase/migrations', import.meta.url)).sort()) {
    const [, version] = /^(\d{14})_[a-z0-9_]+\.sql$/.exec(file) ?? [];
    assert.ok(version, `${file}: named <14 digits>_<name>.sql`);
    assert.equal(seen.get(version), undefined, `${file} has the version of ${seen.get(version)}`);
    seen.set(version, file);
  }
});
