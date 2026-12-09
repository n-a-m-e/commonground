#!/usr/bin/env bash
# Shared preview checks. Candidate and normal CI use the same Nix targets.
set -euo pipefail
nix flake check --no-update-lock-file --option sandbox true --print-build-logs
nix run .#review-dates --no-update-lock-file -- --as-of "$(TZ=Australia/Sydney date +%F)"
nix build .#site --no-update-lock-file --option sandbox true --out-link result-site
nix run .#browser-smoke --no-update-lock-file -- result-site
nix build .#web-conformance --no-update-lock-file --option sandbox true --out-link result-web-conformance
nix run .#browser-smoke --no-update-lock-file -- result-web-conformance --sql-probe
