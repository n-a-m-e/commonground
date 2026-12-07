#!/usr/bin/env bash
# Network-enabled dependency update; not the sandbox build.
set -euo pipefail
repo="$(pwd)"
dest="$repo/nix/wasm-reference/locks"
mkdir -p "$dest"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cp -R "$WASM_TEMPLATE_SRC/." "$work/"
chmod -R u+w "$work"
cd "$work"
python3 "$repo/nix/wasm-reference/web-only.py"
cat "$repo/nix/wasm-reference/offline.gradle.kts" >> build.gradle.kts
export CG_CAPTURE_LOCKS="$dest"
export GRADLE_USER_HOME="$work/.gradle-home"
gradle --no-daemon --no-configuration-cache --no-build-cache :webApp:wasmJsBrowserDistribution
test -s kotlin-js-store/wasm/yarn.lock
cp kotlin-js-store/wasm/yarn.lock "$dest/workspace.yarn.lock"
test -s "$dest/tooling.yarn.lock"
test -s "$dest/tooling.package.json"
for kind in workspace tooling; do
    echo "Prefetching immutable Yarn archives: $kind"
    # The pinned Nixpkgs prefetcher uses console.log(hash), where hash
    # already contains a newline from nix-hash. Ignore the trailing blank line.
    prefetch-yarn-deps "$dest/$kind.yarn.lock" | tee "$work/$kind.prefetch.log"
    awk 'NF { last=$0 } END { print last }' "$work/$kind.prefetch.log" > "$dest/$kind.hash"
    if ! grep -Eq '^[0-9a-df-np-sv-z]{52}
done
 "$dest/$kind.hash"; then
        echo "Invalid Nix base32 cache hash for $kind:" >&2
        cat "$dest/$kind.hash" >&2
        exit 1
    fi
    echo "Verified candidate cache hash ($kind): $(cat "$dest/$kind.hash")"
done
