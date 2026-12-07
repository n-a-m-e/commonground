#!/usr/bin/env bash
# Explicit network-enabled maintenance. Never deploy from unreviewed candidate locks.
set -euo pipefail
nix flake lock
git add flake.lock
nix develop .#reference-lock-update --command bash nix/update-js-locks.sh reference
nix develop --command bash nix/update-js-locks.sh web
nix develop --command uv lock --project catalogue
git add nix/wasm-reference/locks/yarn.{lock,json} nix/compose-catalogue/locks/yarn.{lock,json} catalogue/uv.lock
for pair in 'wasm-reference-deps-update:nix/wasm-reference/deps.json' 'gradle-deps-update:nix/compose-catalogue/deps.json'; do
    target="${pair%%:*}"
    lock="${pair#*:}"
    nix build ".#$target" --out-link result-updater
    USE_BWRAP=0 ./result-updater
    python_lock_check='import json,sys; d=json.load(open(sys.argv[1])); assert any(not k.startswith("!") for k in d); assert "registry.yarnpkg.com" not in json.dumps(d) and "registry.npmjs.org" not in json.dumps(d), "Unexpected registry in Gradle lock"'
    nix develop --command python3 -c "$python_lock_check" "$lock"
    git add "$lock"
done
