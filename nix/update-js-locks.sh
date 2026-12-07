#!/usr/bin/env bash
# Network-enabled lock update only; production builds use direct Nix fetchurl.
set -euo pipefail
repo="$(pwd)"
kind="${1:?Specify reference or web}"
case "$kind" in
    reference) dest="$repo/nix/wasm-reference/locks"; source="$WASM_TEMPLATE_SRC" ;;
    web) dest="$repo/nix/compose-catalogue/locks"; source="$repo" ;;
    *) echo "Unknown target: $kind" >&2; exit 1 ;;
esac
mkdir -p "$dest"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir "$work/src"
if [[ "$kind" == reference ]]; then
    cp -R "$source/." "$work/src/"
else
    git archive HEAD | tar -x -C "$work/src"
fi
chmod -R u+w "$work/src"
cd "$work/src"
if [[ "$kind" == reference ]]; then
    python3 "$repo/nix/wasm-reference/web-only.py"
fi
cat "$repo/nix/wasm-tools.gradle.kts" >> build.gradle.kts
export GRADLE_USER_HOME="$work/gradle-home"
export CG_YARN="$(command -v yarn)"
export CG_BINARYEN="$(command -v wasm-opt)"
export YARN_CACHE_FOLDER="$work/cache"
export YARN_IGNORE_SCRIPTS=true YARN_IGNORE_PATH=true
unset CG_OFFLINE_MIRROR YARN_YARN_OFFLINE_MIRROR
if test -s "$dest/yarn.lock"; then
    mkdir -p kotlin-js-store/wasm
    cp "$dest/yarn.lock" kotlin-js-store/wasm/yarn.lock
fi
gradle --no-daemon --no-configuration-cache --stacktrace :kotlinWasmStoreYarnLock
test -s kotlin-js-store/wasm/yarn.lock
node "$repo/nix/yarn-lock-to-json.cjs" "$YARN_LOCK_PARSER" kotlin-js-store/wasm/yarn.lock > "$work/yarn.json"
if test -s "$dest/yarn.lock"; then cmp "$dest/yarn.lock" kotlin-js-store/wasm/yarn.lock; fi
if test -s "$dest/yarn.json"; then cmp "$dest/yarn.json" "$work/yarn.json"; fi
cp kotlin-js-store/wasm/yarn.lock "$dest/yarn.lock"
cp "$work/yarn.json" "$dest/yarn.json"
echo "Direct immutable Yarn archives ($kind):"
cat "$dest/yarn.json"
