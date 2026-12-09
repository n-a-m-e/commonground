#!/usr/bin/env bash
# Shared locked Matrix test. Network is used only for the explicit credential-free route probe.
set -euo pipefail
evidence="${1:?Evidence directory}"
mkdir -p "$evidence"
git rev-parse HEAD > "$evidence/commit.txt"
sha256sum flake.lock nix/compose-catalogue/deps.json > "$evidence/inputs.txt"
nix build .#matrix-candidate --no-update-lock-file --option sandbox true --print-build-logs --out-link result-jvm 2>&1 | tee "$evidence/jvm.log"
cp result-jvm/matrix-tests.txt "$evidence/"
nix hash path "$(readlink -f result-jvm)" > "$evidence/nar-hash.txt"
timeout 360 result-jvm/tor-route-probe/run 2>&1 | tee "$evidence/live-tor.log"
sha256sum -c "$evidence/inputs.txt"
printf '%s\n' 'Development evidence only; release_authorized=false' > "$evidence/status.txt"
