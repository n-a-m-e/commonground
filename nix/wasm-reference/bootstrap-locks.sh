#!/usr/bin/env bash
# Hermeto-inspired native Yarn mirror experiment; only the update stage is online.
set -euo pipefail
repo="$(pwd)"
dest="$repo/nix/wasm-reference/locks"
mkdir -p "$dest"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/src" "$work/capture" "$work/home" "$work/cache"
cp -R "$WASM_TEMPLATE_SRC/." "$work/src/"
chmod -R u+w "$work/src"
cd "$work/src"
python3 "$repo/nix/wasm-reference/web-only.py"
cat "$repo/nix/wasm-reference/offline.gradle.kts" >> build.gradle.kts
export CG_CAPTURE_LOCKS="$work/capture"
export GRADLE_USER_HOME="$work/gradle-home"
export HOME="$work/home"
export CG_NODE="$(command -v node)"
export CG_YARN="$(command -v yarn)"
export YARN_CACHE_FOLDER="$work/cache"
export YARN_IGNORE_SCRIPTS=true YARN_IGNORE_PATH=true
export YARN_YARN_OFFLINE_MIRROR_PRUNING=false
unset YARN_YARN_OFFLINE_MIRROR CG_OFFLINE_MIRROR
"$CG_NODE" --version
test "$("$CG_YARN" --version)" = 1.22.22
if test -s "$dest/workspace.yarn.lock"; then
    mkdir -p kotlin-js-store/wasm
    cp "$dest/workspace.yarn.lock" kotlin-js-store/wasm/yarn.lock
fi
gradle --no-daemon --no-configuration-cache :webApp:wasmJsBrowserDistribution --dry-run | tee "$work/tasks.txt"
if grep -E '(^|:)[^[:space:]]*[Ww]ebpack' "$work/tasks.txt"; then
    echo "Unexpected Webpack task in reference production graph" >&2; exit 1
fi
gradle --no-daemon --stacktrace --no-configuration-cache --no-build-cache :webApp:wasmJsBrowserDistribution
test -s webApp/build/dist/wasmJs/productionExecutable/reference.mjs
test -s webApp/build/dist/wasmJs/productionExecutable/importmap-loader.js
test -s kotlin-js-store/wasm/yarn.lock
cp kotlin-js-store/wasm/yarn.lock "$work/capture/workspace.yarn.lock"
kinds=(workspace)
locks=(workspace.yarn.lock)
if test -s "$work/capture/tooling.dir"; then
    test -s "$work/capture/tooling.yarn.lock"
    test -s "$work/capture/tooling.package.json"
    kinds+=(tooling)
    locks+=(tooling.yarn.lock tooling.package.json)
fi
echo "Production dependency groups: ${kinds[*]}"
# Use actual generated workspace and tooling directories, not synthetic manifests.
# Hermeto first fills the local cache and then performs an offline reinstall.
mkdir -p "$work/combined"
for kind in "${kinds[@]}"; do
    project="$(cat "$work/capture/$kind.dir")"
    test -s "$project/package.json"
    test -s "$project/yarn.lock"
    mkdir -p "$work/$kind-mirror"
    (
        cd "$project"
        yarn install --frozen-lockfile --non-interactive --ignore-scripts --disable-pnp --no-default-rc --ignore-engines
        YARN_YARN_OFFLINE_MIRROR="$work/$kind-mirror" yarn install --offline --frozen-lockfile --skip-integrity-check --non-interactive --ignore-scripts --disable-pnp --no-default-rc --ignore-engines
    )
    cmp "$project/yarn.lock" "$work/capture/$kind.yarn.lock"
    # Combine native archives without renaming/repacking; reject cross-project collisions.
    shopt -s nullglob
    for archive in "$work/$kind-mirror/"*; do
        test -f "$archive" && test ! -L "$archive"
        target="$work/combined/$(basename "$archive")"
        if test -e "$target"; then
            cmp "$archive" "$target"
        else
            cp "$archive" "$target"
        fi
    done
done
# Clean-cache verification: neither original node_modules nor Yarn cache may satisfy this check.
for kind in "${kinds[@]}"; do
    project="$(cat "$work/capture/$kind.dir")"
    (
        cd "$project"
        find . -type d -name node_modules -prune -exec rm -rf {} +
        YARN_CACHE_FOLDER="$work/verify-$kind" YARN_YARN_OFFLINE_MIRROR="$work/combined" yarn install --offline --frozen-lockfile --non-interactive --ignore-scripts --disable-pnp --no-default-rc --ignore-engines
    )
    cmp "$project/yarn.lock" "$work/capture/$kind.yarn.lock"
done
# Do not silently replace reviewed locks. Candidate archives are staged only in CI.
for lock in "${locks[@]}"; do
    if test -e "$dest/$lock"; then cmp "$dest/$lock" "$work/capture/$lock"; fi
    cp "$work/capture/$lock" "$dest/$lock"
done
rm -rf "$dest/native-mirror"
mv "$work/combined" "$dest/native-mirror"
echo "Native mirror verified with empty Yarn caches: $(find "$dest/native-mirror" -type f | wc -l) archives"

touch "$dest/native-mirror/.keep"
