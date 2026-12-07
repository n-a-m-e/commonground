// Translate a reviewed Yarn Classic lock into direct Nix fetchurl inputs.
// Use Nixpkgs' upstream Yarn lock parser. No package downloading, rewriting or repacking.
const fs = require("fs");
const path = require("path");
const assert = require("assert");
const [parserPath, lockPath] = process.argv.slice(2);
const parsed = require(parserPath).parse(fs.readFileSync(lockPath, "utf8"));
assert.strictEqual(parsed.type, "success", "Invalid Yarn Classic lock");
const entries = new Map();
for (const [key, pkg] of Object.entries(parsed.object)) {
    if (/@(?:file|link):/.test(key)) {
        assert(!pkg.resolved || /^(?:file:|link:|\.\.?\/)/.test(pkg.resolved), "Unexpected remote local dependency: " + key);
        continue;
    }
    const resolved = new URL(pkg.resolved);
    assert(resolved.protocol === "https:" && ["registry.yarnpkg.com", "registry.npmjs.org"].includes(resolved.hostname)
        && !resolved.username && !resolved.password && !resolved.search, "Unexpected registry dependency: " + key);
    const match = resolved.pathname.match(/^\/(?:(@[^/]+)\/)?[^/]+\/-\/([^/]+\.tgz)$/);
    assert(match, "Unsupported registry archive path: " + resolved.pathname);
    const name = (match[1] ? match[1] + "-" : "") + match[2];
    assert(/^[A-Za-z0-9@._+-]+$/.test(name), "Invalid mirror filename");
    const integrity = String(pkg.integrity || "").split(/\s+/).find(x => /^sha512-[A-Za-z0-9+/]+={0,2}$/.test(x))
        || String(pkg.integrity || "").split(/\s+/).find(x => /^sha256-[A-Za-z0-9+/]+={0,2}$/.test(x));
    assert(integrity, "Missing strong lockfile integrity: " + key);
    resolved.hash = "";
    const record = { name, url: resolved.href, hash: integrity };
    if (entries.has(name)) assert.deepStrictEqual(entries.get(name), record, "Mirror filename collision: " + name);
    entries.set(name, record);
}
console.log(JSON.stringify([...entries.values()].sort((a, b) => a.name.localeCompare(b.name, "en")), null, 2));
