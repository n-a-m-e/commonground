#!/usr/bin/env bash
# Run locally or in CI with a checkout of AndroidPoet/tor-kmp.
set -euo pipefail
upstream="$(realpath "${1:?Specify upstream tor-kmp Git checkout}")"
evidence="$(realpath -m "${2:?Specify evidence directory}")"
cd "$(git rev-parse --show-toplevel)"
commit=991d6c0adef6a61d46f90848088fd748336cdcb4
test "$(git -C "$upstream" rev-parse HEAD)" = "$commit"
mkdir -p "$evidence"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
# Use the committed bytes, never local edits or generated native artifacts.
git -C "$upstream" archive "$commit" native | tar -xf - -C "$work"
printf '%s\n' "$commit" > "$evidence/upstream-commit.txt"
sha256sum "$work/native/Cargo.lock" | cut -d ' ' -f1 > "$evidence/cargo-lock-sha256.txt"
sha256sum flake.lock > "$evidence/flake-lock.txt"
# Native importCargoLock fetches checksummed crates; Cargo compiles in the Nix sandbox.
# Require actual local compilation and JNI execution, not a substituted output.
args=(--impure --file nix/tor-native-probe.nix --arg src "$work/native" --option sandbox true --max-jobs 2 --cores 4 --no-link --print-out-paths --print-build-logs)
nix build "${args[@]}" 2>&1 | tee "$evidence/build.log"
grep -F 'cargoBuildHook flags:' "$evidence/build.log"
grep -F 'tor-kmp native library loaded and JNI call returned 32 bytes' "$evidence/build.log"
out=$(nix build "${args[@]}")
test -s "$out/lib/libtorkmp.so"
nix hash path --type sha256 "$out" > "$evidence/nar-hash.txt"
(cd "$out"; sha256sum lib/libtorkmp.so) > "$evidence/files.txt"
sha256sum -c "$evidence/flake-lock.txt"
git diff --exit-code -- flake.lock
