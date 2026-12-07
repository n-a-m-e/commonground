#!/usr/bin/env bash
# Explicit network-enabled maintenance. Never deploy from unreviewed candidate locks.
set -euo pipefail
case "${1:-all}" in
  all)
    nix flake lock
    git add flake.lock
    nix develop .#npm-experiment --command bash nix/update-npm-lock.sh reference
    nix develop --command bash nix/update-js-locks.sh web
    git add nix/wasm-reference/npm/{package-lock.json,cache.hash} nix/compose-catalogue/locks/yarn.{lock,json}
    ;;
  --gradle-only) ;;
  *) echo "Usage: bash nix/update-locks.sh [all|--gradle-only]" >&2; exit 1 ;;
esac
for pair in 'wasm-reference-deps-update:nix/wasm-reference/deps.json' 'gradle-deps-update:nix/compose-catalogue/deps.json'; do
    target="${pair%%:*}"
    lock="${pair#*:}"
    nix build ".#$target" --out-link result-updater
    USE_BWRAP=0 ./result-updater
    python_lock_check='import json,sys; d=json.load(open(sys.argv[1])); assert any(not k.startswith("!") for k in d); assert "registry.yarnpkg.com" not in json.dumps(d) and "registry.npmjs.org" not in json.dumps(d), "Unexpected registry in Gradle lock"'
    nix develop --command python3 -c "$python_lock_check" "$lock"
    git add "$lock"
done
