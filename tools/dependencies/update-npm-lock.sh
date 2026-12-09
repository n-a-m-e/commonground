#!/usr/bin/env bash
# Explicit network-enabled maintenance; production builds use reviewed native Nix cache.
set -euo pipefail
repo="$(pwd)"
kind="${1:?Specify web, matrix or workspace}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir "$work/src"
case "$kind" in
  matrix)
    [[ "${CG_MATRIX_CANDIDATE:-}" == 1 && "${GITHUB_ACTIONS:-}" == true ]] || exit 2
    dest="$repo/nix/compose-catalogue/npm"
    cp -R "${CG_MATRIX_SRC:?Run through nix run .#update-locks}/." "$work/src/"
    ;;
  workspace)
    [[ "${CG_WORKSPACE_CANDIDATE:-}" == 1 && "${GITHUB_ACTIONS:-}" == true ]] || exit 2
    dest="$repo/nix/compose-catalogue/npm"
    cp -R "${CG_WORKSPACE_SRC:?Run through nix run .#update-locks}/." "$work/src/"
    ;;
  web)
    dest="$repo/nix/compose-catalogue/npm"
    cp -R "${CG_WEB_SRC:?Run through nix run .#update-locks}/." "$work/src/"
    ;;
  *) echo "Unknown target: $kind" >&2; exit 1 ;;
esac
chmod -R u+w "$work/src"
mkdir -p "$dest"
cd "$work/src"
printf '\nkotlin.js.yarn=false\n' >> gradle.properties
cat "${CG_WASM_TOOLS:?Missing Nix tool configuration}" >> build.gradle.kts
export GRADLE_USER_HOME="$work/gradle-home"
export CG_NODE="$(command -v node)" CG_BINARYEN="$(command -v wasm-opt)"
export npm_config_cache="$work/npm-cache"
export npm_config_audit=false npm_config_fund=false npm_config_ignore_scripts=true npm_config_update_notifier=false
unset CG_OFFLINE_NPM
scope="$kind"
if [[ "$kind" == workspace ]]; then scope=all; fi
gradle --no-daemon --no-configuration-cache --stacktrace "-Pcg.scope=$scope" :kotlinWasmStorePackageLock
test -s kotlin-js-store/wasm/package-lock.json
if [[ "$kind" == matrix ]]; then
    export CG_TOOLING_RECORD="$work/tooling-package-lock.json"
    gradle --no-daemon --no-configuration-cache --stacktrace --rerun-tasks "-Pcg.scope=matrix" :kotlinWasmToolingSetup
    test -s "$CG_TOOLING_RECORD"
    mkdir -p "$dest/tooling"
    NPM_FETCHER_VERSION=1 prefetch-npm-deps "$CG_TOOLING_RECORD" | tee "$work/tooling-prefetch.log"
    grep -E '^sha256-[A-Za-z0-9+/]{43}=
NPM_FETCHER_VERSION=1 prefetch-npm-deps kotlin-js-store/wasm/package-lock.json | tee "$work/prefetch.log"
grep -E '^sha256-[A-Za-z0-9+/]{43}=$' "$work/prefetch.log" | tail -1 > "$work/cache.hash"
test -s "$work/cache.hash"
# Publish the pair only after prefetch succeeded.
cp kotlin-js-store/wasm/package-lock.json "$dest/package-lock.json"
cp "$work/cache.hash" "$dest/cache.hash"
 "$work/tooling-prefetch.log" | tail -1 > "$dest/tooling/cache.hash"
    cp "$CG_TOOLING_RECORD" "$dest/tooling/package-lock.json"
    git -C "$repo" add -N "$dest/tooling/cache.hash" "$dest/tooling/package-lock.json"
fi
NPM_FETCHER_VERSION=1 prefetch-npm-deps kotlin-js-store/wasm/package-lock.json | tee "$work/prefetch.log"
grep -E '^sha256-[A-Za-z0-9+/]{43}=$' "$work/prefetch.log" | tail -1 > "$work/cache.hash"
test -s "$work/cache.hash"
# Publish the pair only after prefetch succeeded.
cp kotlin-js-store/wasm/package-lock.json "$dest/package-lock.json"
cp "$work/cache.hash" "$dest/cache.hash"
