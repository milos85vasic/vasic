// @ts-check
// /cover-letter/ — the HTML cover letter in 15 languages. It replaces the public
// cover-letter PDFs, which must stay gone (operator decision 2026-12-27).
// Canonical/hreflang URLs are production URLs, resolved against the local server
// by swapping the origin, as in expertise.spec.js.
const { test, expect } = require('@playwright/test');
const { AxeBuilder } = require('@axe-core/playwright');
const { MV_BASE } = require('../env.js');

const CANON = 'https://milosvasic.ru';
const LANGS = ['en', 'sr', 'ru', 'de', 'es', 'fr', 'be', 'zh', 'kk', 'hi', 'ja', 'ko', 'ar', 'tr', 'fa'];
const RTL = new Set(['ar', 'fa']);
const page_ = (l) => '/cover-letter/' + (l === 'en' ? '' : l + '/');
const home = (l) => (l === 'en' ? '/' : `/${l}/`);
const local = (u) => (u.startsWith(CANON) ? MV_BASE + u.slice(CANON.length) : u);

test.describe('milosvasic.ru cover letter', () => {
  for (const l of LANGS) {
    test(`${page_(l)} renders, is linked from the home page and links only to live pages`, async ({ page, request }) => {
      const errors = [];
      // Chromium reports "Transition was skipped" when a click interrupts the site-wide cross-document
      // view transition (milosvasic.css); the navigation itself is unaffected.
      page.on('pageerror', (e) => { if (e.message !== 'Transition was skipped') errors.push(e.message); });
      // The visitor's route: the hero button of the same-language home page.
      await page.goto(MV_BASE + home(l));
      const button = page.locator(`a.od-btn[href="${page_(l)}"]`);
      await expect(button).toHaveCount(1);
      await button.click();
      await expect(page).toHaveURL(MV_BASE + page_(l));

      expect(await page.getAttribute('html', 'lang')).toBe(l);
      expect(await page.getAttribute('html', 'dir')).toBe(RTL.has(l) ? 'rtl' : 'ltr');
      await expect(page.locator('h1')).toHaveCount(1);
      const letter = page.locator('.mv-area-story');
      await expect(letter.locator('p')).toHaveCount(8);
      for (const fact of ['Harness', 'Leica Geosystems', 'Bosch', 'Svord Industries', 'TN-TECH', 'Fundamental Kotlin', 'Android-Toolkit', 'C2']) {
        await expect(letter).toContainText(fact);
      }

      expect(await page.getAttribute('link[rel="canonical"]', 'href')).toBe(CANON + page_(l));
      const alternates = await page.$$eval('link[rel="alternate"][hreflang]', (els) => els.map((e) => e.getAttribute('href')));
      expect(alternates).toHaveLength(LANGS.length + 1);
      const links = await letter.locator('a').evaluateAll((els) => els.map((e) => /** @type {HTMLAnchorElement} */ (e).href));
      expect(links).toHaveLength(2);
      for (const u of [...alternates, ...links]) expect((await request.get(local(u))).status(), u).toBe(200);
      expect(errors).toEqual([]);
    });

    test(`${page_(l)} fits 400px and has no WCAG A/AA violation`, async ({ page }) => {
      await page.setViewportSize({ width: 400, height: 800 });
      await page.goto(MV_BASE + page_(l));
      const o = await page.evaluate(() => ({ sw: document.documentElement.scrollWidth, cw: document.documentElement.clientWidth }));
      expect(o.sw).toBeLessThanOrEqual(o.cw + 1);
      const axe = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa']).analyze();
      expect(axe.violations.map((v) => v.id)).toEqual([]);
    });
  }

  // `/` translates itself to the browser language on a first visit; the button must follow its label.
  for (const l of ['en', 'ru', 'de', 'ar', 'ja']) {
    test(`/ in a ${l} browser links the letter in the same language`, async ({ browser }) => {
      const context = await browser.newContext({ locale: l });
      const page = await context.newPage();
      await page.goto(MV_BASE + '/');
      expect(await page.getAttribute('html', 'lang')).toBe(l);
      const button = page.locator('a[data-i18n="hero.cl"]');
      await expect(button).toHaveAttribute('href', page_(l));
      await button.click();
      await expect(page).toHaveURL(MV_BASE + page_(l));
      await context.close();
    });
  }

  test('no cover-letter PDF is published, and the CV PDFs are (positive control)', async ({ request }) => {
    for (const l of LANGS) {
      const L = l.toUpperCase();
      expect((await request.get(`${MV_BASE}/downloads/Milos_Vasic_CV_${L}.pdf`)).status(), L).toBe(200);
      expect((await request.get(`${MV_BASE}/downloads/Milos_Vasic_Cover_Letter_${L}.pdf`)).status(), L).toBe(404);
    }
  });
});
