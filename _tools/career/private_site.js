// Twin of private_site.py: resolve a milosvasic.ru site file from submodules/_private first, then milosvasic.ru.
// Nothing is copied or written into either tree.
const fs = require("fs"), path = require("path");
const REPO = path.resolve(__dirname, "../..");
const ROOTS = [path.join(REPO, "submodules", "_private"), path.join(REPO, "milosvasic.ru")];
function resolve(rel) {
  for (const r of ROOTS) {
    const f = path.join(r, rel);
    if (path.resolve(f).startsWith(path.resolve(r) + path.sep) && fs.existsSync(f) && fs.statSync(f).isFile()) return f;
  }
  return null;
}
function need(rel) {
  const f = resolve(rel);
  if (!f) throw new Error("site file " + rel + " is in neither submodules/_private nor milosvasic.ru");
  return f;
}
module.exports = { REPO, ROOTS, resolve, need };
