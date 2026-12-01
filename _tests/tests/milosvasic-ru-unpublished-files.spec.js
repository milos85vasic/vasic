// @ts-check
const { test, expect } = require('@playwright/test');
const { MV_BASE } = require('../env.js');

// Regression guard (2026-12-01): the repository's governance documents and the
// VERSION source file were served publicly on milosvasic.ru. They stay in the
// repository and are listed in `exclude` in milosvasic.ru/_config.yml.
const UNPUBLISHED = ['CLAUDE.md', 'AGENTS.md', 'QWEN.md', 'GEMINI.md', 'CONTINUATION.md', 'VERSION'];

test.describe('milosvasic.ru does not publish repository-only files', () => {
  // Positive control: the server really serves a milosvasic.ru build, so the 404s
  // below are not caused by an empty or foreign web root.
  test('the milosvasic.ru build is served (positive control)', async ({ request }) => {
    expect((await request.get(`${MV_BASE}/`)).status()).toBe(200);
    const cname = await request.get(`${MV_BASE}/CNAME`);
    expect(cname.status()).toBe(200);
    expect((await cname.text()).trim()).toBe('milosvasic.ru');
  });

  for (const name of UNPUBLISHED) {
    test(`/${name} is not published`, async ({ request }) => {
      expect((await request.get(`${MV_BASE}/${name}`)).status()).toBe(404);
    });
  }
});
