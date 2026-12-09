#!/usr/bin/env bash
# Independent native Tor conformance using the single pinned root flake.
set -euo pipefail
evidence="$(realpath -m "${1:?Specify evidence directory}")"
cd "$(git rev-parse --show-toplevel)"
mkdir -p "$evidence"
python3 - <<'PY' > "$evidence/upstream-source.json"
import json
d = json.load(open("flake.lock"))
node = d["nodes"][d["nodes"]["root"]["inputs"]["tor-kmp-src"]]
assert node["flake"] is False
print(json.dumps(node["locked"], sort_keys=True))
PY
sha256sum flake.lock > "$evidence/flake-lock.txt"
args=(--no-update-lock-file --option sandbox true --max-jobs 2 --cores 4 --no-link --print-out-paths --print-build-logs)
nix build .#tor-native "${args[@]}" 2>&1 | tee "$evidence/initial.log"
nix build .#tor-native --rebuild "${args[@]}" 2>&1 | tee "$evidence/build.log"
grep -F 'cargoBuildHook flags:' "$evidence/build.log"
grep -F 'tor-kmp native library loaded and JNI call returned 32 bytes' "$evidence/build.log"
out=$(nix build .#tor-native "${args[@]}")
test -s "$out/lib/libtorkmp.so"
nix hash path --type sha256 "$out" > "$evidence/nar-hash.txt"
(cd "$out"; sha256sum lib/libtorkmp.so) > "$evidence/files.txt"
sha256sum -c "$evidence/flake-lock.txt"
git diff --exit-code HEAD
