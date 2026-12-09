#!/usr/bin/env bash
# Explicit network-enabled maintenance; production builds use reviewed native Nix cache.
set -euo pipefail
repo="$(pwd)"
kind="${1:?Specify reference, web or matrix}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir "$work/src"
case "$kind" in
  reference)
    dest="$repo/nix/wasm-reference/npm"
    cp -R "$WASM_TEMPLATE_SRC/." "$work/src/"
    ;;
  matrix)
    [[ "${CG_MATRIX_CANDIDATE:-}" == 1 && "${GITHUB_ACTIONS:-}" == true ]] || exit 2
    dest="$repo/nix/compose-catalogue/npm"
    cp -R "${CG_MATRIX_SRC:?Run through nix run .#update-locks}/." "$work/src/"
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
if [[ "$kind" == reference ]]; then
    python3 "${CG_REFERENCE_PATCH:?Missing Nix reference patch}"
fi
printf '\nkotlin.js.yarn=false\n' >> gradle.properties
cat "${CG_WASM_TOOLS:?Missing Nix tool configuration}" >> build.gradle.kts
export GRADLE_USER_HOME="$work/gradle-home"
export CG_NODE="$(command -v node)" CG_BINARYEN="$(command -v wasm-opt)"
export npm_config_cache="$work/npm-cache"
export npm_config_audit=false npm_config_fund=false npm_config_ignore_scripts=true npm_config_update_notifier=false
unset CG_OFFLINE_NPM
scope_args=()
if [[ "$kind" == web || "$kind" == matrix ]]; then scope_args+=("-Pcg.scope=$kind"); fi
gradle --no-daemon --no-configuration-cache --stacktrace "${scope_args[@]}" :kotlinWasmStorePackageLock
test -s kotlin-js-store/wasm/package-lock.json
NPM_FETCHER_VERSION=1 prefetch-npm-deps kotlin-js-store/wasm/package-lock.json | tee "$work/prefetch.log"
grep -E '^sha256-[A-Za-z0-9+/]{43}=$' "$work/prefetch.log" | tail -1 > "$work/cache.hash"
test -s "$work/cache.hash"
# Publish the pair only after prefetch succeeded.
cp kotlin-js-store/wasm/package-lock.json "$dest/package-lock.json"
cp "$work/cache.hash" "$dest/cache.hash"
