// Verify the built guide at its configured mount, without contacting any family server.
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { mkdtemp, readFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { chromium } from 'playwright';

const base = process.env.DOCS_BASE ?? '/';
assert.ok(base.startsWith('/') && base.endsWith('/'), 'DOCS_BASE must begin and end with /');
// The school page's screenshots come from its source, so the guide can grow without
// editing this check; every language must show the same screenshots as the German page.
const schoolShots = {};
for (const lang of ['de', 'en', 'fr', 'es']) {
  const source = await readFile(`docs/${lang === 'de' ? '' : `${lang}/`}school/index.md`, 'utf8');
  schoolShots[lang] = [...source.matchAll(/<Shot\s+name="([\w-]+)"/g)].map((m) => m[1]);
}
assert.ok(schoolShots.de.length > 0, 'the school page shows screenshots');
for (const lang of ['en', 'fr', 'es']) assert.deepEqual(schoolShots[lang], schoolShots.de, `${lang} school page shows the German page's screenshots`);
const origin = 'http://127.0.0.1:4174';
const server = spawn(process.execPath, ['node_modules/vitepress/bin/vitepress.js', 'preview', 'docs', '--host', '127.0.0.1', '--port', '4174'], { stdio: 'inherit', env: process.env });
const output = await mkdtemp(join(tmpdir(), 'wuselwall-docs-preview-'));
let browser;
try {
  let ready = false;
  for (let i = 0; i < 100; i++) {
    if (server.exitCode !== null) throw new Error('Guide preview exited');
    try { ready = (await fetch(`${origin}${base}fr/`)).ok; } catch { /* starting */ }
    if (ready) break;
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
  assert.ok(ready, 'local guide ready');
  browser = await chromium.launch();
  for (const [lang, search, text] of [['de', 'Search', 'Stundenplan'], ['en', 'Search', 'timetable'], ['fr', 'Rechercher', 'cartable'], ['es', 'Buscar', 'mochila']]) {
    const prefix = lang === 'de' ? base : `${base}${lang}/`;
    const context = await browser.newContext({ locale: lang === 'en' ? 'en-GB' : `${lang}-${lang.toUpperCase()}`, viewport: { width: 1280, height: 900 }, colorScheme: 'light' });
    const page = await context.newPage();
    const errors = [];
    page.on('pageerror', (error) => errors.push(error.message));
    await page.goto(`${origin}${prefix}school/`);
    assert.equal(await page.locator('html').getAttribute('lang'), lang);
    await page.waitForFunction((code) => [...document.querySelectorAll('img.shot')].every((img) => img.src.includes(`/screenshots/${code}/`)), lang);
    // Every <Shot> of this language's page renders, in order, as its localized light and dark image.
    const names = schoolShots[lang];
    for (const [theme, suffix] of [['light', ''], ['dark', '-dark']]) {
      const srcs = await page.locator(`img.shot-${theme}`).evaluateAll((imgs) => imgs.map((img) => img.getAttribute('src')));
      assert.deepEqual(srcs, names.map((name) => `${base}screenshots/${lang}/${name}${suffix}.png`), `${lang} school ${theme} screenshots`);
    }
    for (const src of await page.locator('img.shot').evaluateAll((imgs) => imgs.map((img) => img.getAttribute('src')))) {
      const response = await page.request.get(origin + src);
      assert.equal(response.status(), 200, src);
      assert.equal(response.headers()['content-type'], 'image/png', src);
    }
    const themeBox = await page.locator('.VPNavBarAppearance button').boundingBox();
    assert.ok(themeBox && themeBox.x >= 0 && themeBox.x + themeBox.width <= 1280, `${lang} theme control fits the desktop header`);
    // Search is scoped to the selected locale and its controls are translated.
    await page.locator('.DocSearch-Button').or(page.locator('.VPNavBarSearch button')).first().click();
    const input = page.locator('#localsearch-input');
    assert.equal(await input.getAttribute('placeholder'), search);
    await input.fill(text);
    await page.locator('.VPContent').waitFor();
    await page.waitForFunction((prefix) => [...document.querySelectorAll('#localsearch-list a')].some((a) => a.getAttribute('href')?.startsWith(prefix)), prefix);
    for (const href of await page.locator('#localsearch-list a').evaluateAll((links) => links.map((a) => a.getAttribute('href')))) {
      assert.ok(href.startsWith(prefix) && (lang !== 'de' || !/^\/(en|fr|es)\//.test(href)), `${lang} search remains localized`);
    }
    await page.keyboard.press('Escape');
    // Language changes preserve the corresponding guide route.
    const other = lang === 'fr' ? 'es' : 'fr';
    await page.locator('.VPNavBarTranslations button').click();
    await page.locator(`.VPNavBarTranslations a[href="${base}${other}/school/"]`).click();
    await page.waitForURL(`${origin}${base}${other}/school/`);
    await page.waitForFunction((code) => document.documentElement.lang === code, other);
    await page.goto(`${origin}${prefix}school/`);
    for (const dark of [false, true]) {
      const isDark = () => page.locator('html').evaluate((el) => el.classList.contains('dark'));
      if ((await isDark()) !== dark) await page.locator('.VPNavBarAppearance button').click();
      await page.waitForFunction((expected) => document.documentElement.classList.contains('dark') === expected, dark);
      assert.equal(await isDark(), dark);
      assert.equal(await page.locator('img.shot-dark').first().isVisible(), dark);
      assert.equal(await page.locator('img.shot-light').first().isVisible(), !dark);
      await page.screenshot({ path: join(output, `${lang}-${dark ? 'dark' : 'light'}.png`) });
    }
    await page.setViewportSize({ width: 390, height: 844 });
    await page.goto(`${origin}${prefix}guide/setup`);
    assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), `${lang} phone layout`);
    await page.locator('.VPLocalNav .menu').click();
    const sideLink = page.locator(`.VPSidebar a[href="${prefix}settings/security"]`).first();
    await sideLink.click();
    await page.waitForURL(`${origin}${prefix}settings/security`);
    assert.deepEqual(errors, [], `${lang} has no runtime errors`);
    await context.close();
  }
  console.log(`Guide browser checks passed at ${base}: DE/EN/FR/ES pages, search, language switching, both themes, screenshots and mobile navigation. Previews: ${output}`);
} finally {
  await browser?.close();
  if (server.exitCode === null) {
    const closed = once(server, 'close'); server.kill('SIGTERM'); await closed;
  }
}
