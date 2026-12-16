// A localized milosvasic.ru page keeps the visitor in its language. Until
// 2026-12-16 the shared layout linked /#work, /#experience, /#skills, /#contact
// and /#top from every page (so /ja/ landed on the English root), and the
// localized portfolio cards linked the English product pages. Reads the built
// _site, then clicks through in a real browser.
const fs = require('fs');
const path = require('path');
const { test, expect } = require('@playwright/test');
const { MV_BASE } = require('../env.js');

const SITE = path.resolve(__dirname, '..', '..', 'milosvasic.ru', '_site');
const LANGS = ['ar', 'be', 'de', 'es', 'fa', 'fr', 'hi', 'ja', 'kk', 'ko', 'ru', 'sr', 'tr', 'zh'];

function htmlFiles(dir) {
  return fs.readdirSync(dir, { withFileTypes: true }).flatMap((e) => {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) return htmlFiles(p);
    return e.name.endsWith('.html') ? [p] : [];
  });
}
const read = (f) => fs.readFileSync(f, 'utf8');
const langOf = (html) => (html.match(/<html[^>]*\slang="([^"]+)"/) || [])[1];
const hrefs = (html) => [...html.matchAll(/<a\s[^>]*?href="([^"]*)"/g)].map((m) => m[1]);
const home = (lang) => (lang === 'en' ? '/' : `/${lang}/`);
function target(urlPath) {
  const f = path.join(SITE, urlPath);
  return urlPath.endsWith('/') ? path.join(f, 'index.html') : f;
}

test('every page: brand and section links stay in the page language and resolve', () => {
  const bad = [];
  const seen = new Set();
  for (const file of htmlFiles(SITE)) {
    const html = read(file);
    if (!html.includes('id="nav-links"')) continue; // article fragments have no chrome
    const lang = langOf(html);
    seen.add(lang);
    const links = hrefs(html).filter((h) => /^\/([a-z]{2}\/)?#/.test(h));
    for (const id of ['top', 'work', 'experience', 'skills', 'contact']) {
      const want = `${home(lang)}#${id}`;
      if (!links.includes(want)) bad.push(`${path.relative(SITE, file)}: no link ${want}`);
    }
    for (const h of links) {
      const [p, id] = h.split('#');
      if (p !== home(lang)) bad.push(`${path.relative(SITE, file)}: ${h} leaves ${lang}`);
      else if (!read(target(p)).includes(`id="${id}"`)) bad.push(`${h}: no id="${id}" on target`);
    }
  }
  expect(bad.slice(0, 20), `${bad.length} defect(s)`).toEqual([]);
  expect([...seen].sort()).toEqual(['en', ...LANGS].sort()); // not vacuously green
});

test('localized pages: no page link drops back to the English tree', () => {
  const bad = [];
  let checked = 0;
  for (const file of htmlFiles(SITE)) {
    const html = read(file);
    const lang = langOf(html);
    if (!LANGS.includes(lang)) continue;
    for (const h of hrefs(html)) {
      if (!h.startsWith('/') || h.startsWith('//') || /^\/(assets|downloads)\//.test(h)) continue;
      checked++;
      const p = h.split(/[#?]/)[0];
      if (!p.split('/').includes(lang)) bad.push(`${path.relative(SITE, file)}: ${h}`);
      else if (!fs.existsSync(target(p))) bad.push(`${path.relative(SITE, file)}: ${h} is missing`);
    }
  }
  expect(bad.slice(0, 20), `${bad.length} defect(s)`).toEqual([]);
  expect(checked).toBeGreaterThan(1000);
});

for (const width of [1440, 390]) {
  for (const lang of ['ja', 'ar']) {
    test(`click-through ${lang} at ${width}px stays on the ${lang} hub`, async ({ page }) => {
      await page.setViewportSize({ width, height: 900 });
      // The site opts into cross-document view transitions; headless Chromium
      // stops producing frames after the second such navigation (seen on the
      // pre-change build too). Reduced motion turns the transition off.
      await page.emulateMedia({ reducedMotion: 'reduce' });
      for (const id of ['work', 'experience', 'skills', 'contact']) {
        await page.goto(`${MV_BASE}/products/${lang}/helixcode.html`);
        if (width < 761) await page.locator('#nav-toggle').click();
        await page.locator(`#nav-links a[href$="#${id}"]`).click();
        await page.waitForURL(`${MV_BASE}/${lang}/#${id}`);
        await expect(page.locator('html')).toHaveAttribute('lang', lang);
        await expect(page.locator(`#${id}`)).toHaveCount(1);
      }
    });
  }
}
