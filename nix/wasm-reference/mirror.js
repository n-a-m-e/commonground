// Adapt Nixpkgs fetchYarnDeps archive names to the native Yarn 1 mirror layout.
// Preserve the original Yarn locks (including Kotlin's embedded tooling lock).
// Naming reference: yarnpkg/yarn v1.22.22 src/fetchers/tarball-fetcher.js.
const fs = require("fs");
const path = require("path");
const url = require("url");
const [libexec, out, ...caches] = process.argv.slice(2);
const parser = require(path.join(libexec, "yarnpkg-lockfile.js"));
const { urlToName } = require(path.join(libexec, "common.js"));
fs.mkdirSync(out, { recursive: true });
for (const cache of caches) {
    const parsed = parser.parse(fs.readFileSync(path.join(cache, "yarn.lock"), "utf8"));
    if (parsed.type !== "success") throw Error("Invalid Yarn lock: " + cache);
    for (const [key, pkg] of Object.entries(parsed.object)) {
        if (/@(?:file|link):/.test(key)) continue;
        const resolved = pkg.resolved;
        if (!resolved || !resolved.startsWith("https://") || !url.parse(resolved).pathname.endsWith(".tgz")) {
            throw Error("Unsupported non-tarball Yarn dependency: " + key);
        }
        if (!pkg.integrity && !/#[a-f0-9]{40}$/i.test(resolved)) throw Error("Missing package integrity: " + key);
        const sourceUrl = resolved.split("#")[0];
        const pathname = url.parse(sourceUrl).pathname;
        const match = pathname.match(/\/(?:(@[^/]+)(?:\/|%2f))?[^/]+\/(?:-|_attachments)\/(?:@[^/]+\/)?([^/]+)$/);
        const name = match ? (match[1] ? match[1] + "-" + match[2] : match[2]) : path.basename(pathname);
        const archive = path.join(cache, urlToName(sourceUrl));
        if (!fs.statSync(archive).isFile()) throw Error("Missing fetched archive: " + archive);
        const target = path.join(out, name);
        if (fs.existsSync(target)) {
            if (!fs.readFileSync(target).equals(fs.readFileSync(archive))) throw Error("Mirror collision: " + name);
        } else fs.symlinkSync(archive, target);
    }
}
