#!/usr/bin/env bash
# Disposable, Yarn-free reference experiment. No published outputs or lock edits.
# Uses Kotlin's standard NPM mode and Nix-supplied node/npm.
set -euo pipefail
repo="$(pwd)"
out="$repo/npm-experiment-results"
mkdir -p "$out"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir "$work/src"
cp -R "$WASM_TEMPLATE_SRC/." "$work/src/"
chmod -R u+w "$work/src"
cd "$work/src"
python3 "$repo/nix/wasm-reference/web-only.py"
printf '\nkotlin.js.yarn=false\n' >> gradle.properties
cat "$repo/nix/wasm-tools.gradle.kts" >> build.gradle.kts
export CG_BINARYEN="$(command -v wasm-opt)"
export GRADLE_USER_HOME="$work/gradle-home"
export npm_config_cache="$work/npm-cache"
export npm_config_audit=false npm_config_fund=false npm_config_ignore_scripts=true
node --version
npm --version
gradle --version
gradle --no-daemon --no-configuration-cache :webApp:wasmJsBrowserDistribution --dry-run | tee "$out/task-graph.txt"
if grep -Ei '(^|:)[^[:space:]]*(Yarn|Webpack|ToolingSetup)' "$out/task-graph.txt"; then
    echo "Unexpected legacy tooling in npm production graph" >&2; exit 1
fi
gradle --no-daemon --no-configuration-cache --stacktrace :webApp:wasmJsBrowserDistribution
lock="$(find kotlin-js-store -name package-lock.json -type f -print -quit)"
test -n "$lock"
cp "$lock" "$out/package-lock.json"
# Reinstall with a clean workspace and the same reviewed package lock and npm cache.
# This tests offline NPM installation, not yet a fully Nix-sandboxed package.
rm -rf build webApp/build shared/build
export npm_config_offline=true
gradle --offline --no-daemon --no-configuration-cache --stacktrace :webApp:wasmJsBrowserDistribution
cmp "$lock" "$out/package-lock.json"
test -s webApp/build/dist/wasmJs/productionExecutable/reference.mjs
test -s webApp/build/dist/wasmJs/productionExecutable/importmap-loader.js
echo "Yarn-free online and offline reference distributions passed"
