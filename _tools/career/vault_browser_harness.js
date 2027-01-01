// Shared helper for the NEW browser-driven vault tests (throttle test, benchmark).  Mirrors the static-server +
// console-page rendering of test_vault_browser.js (which self-executes on require and therefore cannot be imported
// without editing it; it is deliberately NOT modified).  Exposes: startServer(vaultDir) -> {base, close, hits},
// launch() -> chromium browser.
const fs = require("fs"), path = require("path"), http = require("http");
const ROOT = path.resolve(__dirname, "../..");
const SITE_FILES = require("./private_site.js");   // submodules/_private first, then milosvasic.ru
const SITE = SITE_FILES.ROOTS[1];
const { chromium } = require(path.join(ROOT, "_tests/node_modules/playwright-core"));

function renderConsole() {
  const layout = fs.readFileSync(SITE_FILES.need("_layouts/admin_console.html"), "utf8");
  const page = fs.readFileSync(SITE_FILES.need("admin/console.html"), "utf8");
  const fm = page.match(/^---\n([\s\S]*?)\n---\n/);
  const title = /title:\s*"([^"]*)"/.exec(fm[1])[1];
  return layout.replace(/\{\{ page\.title \| escape_once \}\}/g, title)
    .replace(/\{\{ '([^']+)' \| relative_url \}\}/g, "$1")
    .replace("{{ content }}", page.slice(fm[0].length));
}
const mime = { ".js": "text/javascript", ".css": "text/css", ".json": "application/json" };

async function startServer(vaultDir) {
  const hits = { manifest: 0, blob: 0, other: 0 };
  const server = http.createServer((req, res) => {
    const p = decodeURIComponent(req.url.split("?")[0]);
    let file = null, body = null;
    if (p === "/downloads/vault/manifest.json") hits.manifest++;
    else if (p.startsWith("/downloads/vault/")) hits.blob++;
    else hits.other++;
    if (p === "/admin/console.html") body = renderConsole();
    else if (p.startsWith("/downloads/vault/")) file = path.join(vaultDir, p.slice("/downloads/vault/".length));
    else if (p.startsWith("/assets/")) file = SITE_FILES.resolve(p.slice(1));
    if (file && p.startsWith("/downloads/vault/") && !path.resolve(file).startsWith(path.resolve(vaultDir) + path.sep)) file = null;
    if (body === null && file && fs.existsSync(file) && fs.statSync(file).isFile()) body = fs.readFileSync(file);
    if (body === null) { res.writeHead(404); return res.end("nf"); }
    res.writeHead(200, { "content-type": mime[path.extname(p)] || (p.endsWith(".html") ? "text/html" : "application/octet-stream") });
    res.end(body);
  });
  await new Promise((r) => server.listen(0, "127.0.0.1", r));
  return { base: `http://127.0.0.1:${server.address().port}`, hits, close: () => server.close() };
}
const launch = () => chromium.launch();
module.exports = { startServer, launch, SITE, ROOT };
