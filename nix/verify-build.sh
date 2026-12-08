#!/usr/bin/env bash
# Native package verification shared by local developers and CI workers.
# Use separate clean builders for independent evidence; local rebuild alone is not independence.
set -euo pipefail
mode="${1:?Specify prepare, build, compare, routine or site}"
PACKAGE="${2:?Specify split, web or wasm-reference}"
evidence="$(realpath -m "${3:?Specify evidence directory}")"
shift 3
case "$PACKAGE" in split|web|wasm-reference) ;; *) exit 2 ;; esac
cd "$(git rev-parse --show-toplevel)"
mkdir -p "$evidence"
case "$mode" in
prepare)
case "$PACKAGE" in
  split) lock=nix/reproducibility-reference/deps.json ;;
  web) lock=nix/compose-catalogue/deps.json ;;
  wasm-reference) lock=nix/wasm-reference/deps.json ;;
  *) exit 2 ;;
esac
git ls-files --error-unmatch flake.lock gradle/libs.versions.toml "$lock"
python3 nix/check-locks.py "$lock"
ref="path:$PWD#$PACKAGE"
deps="$ref.mitmCache"
if [[ "$PACKAGE" != split ]]; then
  bash nix/retry-nix-build.sh "$evidence/npm-dependencies.log" nix build "$ref.npmCache" --no-link --no-update-lock-file --option sandbox true --max-jobs 2 --print-build-logs
fi
# The application is never built or uploaded by this job.
app_out=$(nix eval --raw --no-update-lock-file "$ref.outPath")
dep_out=$(nix eval --raw --no-update-lock-file "$deps.outPath")
test "$app_out" != "$dep_out"
bash nix/retry-nix-build.sh "$evidence/prepare-dependencies.log" nix build "$deps" --max-jobs 2 --no-link --no-update-lock-file --option sandbox true --print-build-logs
test -d "$dep_out"
test ! -e "$app_out"
nix path-info -r "$dep_out"
nix hash path --type sha256 "$dep_out"
printf 'Prepared locked Maven dependency closure: %s\n' "$dep_out"
git diff --exit-code -- flake.lock
    ;;
build)
ref="path:$PWD#$PACKAGE"
mkdir -p "$evidence"
python3 nix/verify-outputs.py --package "$PACKAGE" --locks . --inputs-only > "$evidence/inputs.txt"
# Prepare dependency closures without compiling the application.
bash nix/retry-nix-build.sh "$evidence/maven-dependencies.log" nix build "$ref.mitmCache" --no-link --no-update-lock-file --option sandbox true --max-jobs 2 --print-build-logs
if [[ "$PACKAGE" != split ]]; then
  bash nix/retry-nix-build.sh "$evidence/npm-dependencies.log" nix build "$ref.npmCache" --no-link --no-update-lock-file --option sandbox true --max-jobs 2 --print-build-logs
fi
bash nix/retry-nix-build.sh "$evidence/native-initial-build.log" nix build "$ref" --max-jobs 2 --no-link --no-update-lock-file --option sandbox true --print-build-logs
nix build "$ref" --max-jobs 2 --no-link --no-update-lock-file --option sandbox true --rebuild --keep-failed --print-build-logs 2>&1 | tee "$evidence/rebuild.log"
if [[ "$PACKAGE" != split ]]; then
  grep -F "> Task :kotlinWasmNpmInstall" "$evidence/rebuild.log" | grep -vE "UP-TO-DATE|SKIPPED|FROM-CACHE|NO-SOURCE"
fi
out=$(nix build "$ref" --no-link --no-update-lock-file --print-out-paths)
test -d "$out"
nix hash path --type sha256 "$out" > "$evidence/nar-hash.txt"
(cd "$out"; find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum) > "$evidence/files.txt"
sha256sum -c "$evidence/inputs.txt"
tar -C "$out" -cf "$evidence/output.tar" .
    ;;
site|routine)
    # Both modes check the actual application and test-only artifacts.
    [[ "$PACKAGE" == web ]]
    if [[ "$mode" == site ]]; then
      bash nix/retry-nix-build.sh "$evidence/flake-check.log" nix flake check --no-update-lock-file --option sandbox true --max-jobs 2 --print-build-logs
    else
      # Routine changes need actual application tests, not synthetic reference builds.
      nix flake check --no-build --no-update-lock-file
      bash nix/retry-nix-build.sh "$evidence/application-checks.log" nix build .#site .#web-conformance .#checks.x86_64-linux.dependency-locks .#checks.x86_64-linux.structure .#checks.x86_64-linux.schema --no-link --no-update-lock-file --option sandbox true --max-jobs 2 --print-build-logs
    fi
    # Both outputs must consume precisely the same locked dependency closures.
    for cache in mitmCache npmCache; do
      test "$(nix eval --raw --no-update-lock-file ".#web.$cache.outPath")" = "$(nix eval --raw --no-update-lock-file ".#web-conformance.$cache.outPath")"
    done
    web=$(nix build .#web --no-link --no-update-lock-file --print-out-paths)
    conformance=$(nix build .#web-conformance --no-link --no-update-lock-file --print-out-paths)
    test -s "$conformance/core-tests.txt"
    test -s "$conformance/matrix-tests.txt"
    test ! -e "$web/matrix-probe"
    cp "$conformance/matrix-tests.txt" "$evidence/matrix-tests.txt"
    nix run .#browser-smoke --no-update-lock-file -- "$conformance" --matrix-probe 2>&1 | tee "$evidence/matrix-probe-browser.log"
    test ! -e "$web/sql-probe"
    nix hash path --type sha256 "$conformance" | tee "$evidence/conformance-nar.txt"
    cp "$conformance/core-tests.txt" "$evidence/core-tests.txt"
    nix run .#browser-smoke --no-update-lock-file -- "$conformance" --sql-probe 2>&1 | tee "$evidence/sql-probe-browser.log"
    nix hash path --type sha256 "$web" | tee "$evidence/web-nar.txt"
    nix run .#review-dates --no-update-lock-file
    site=$(nix build .#site --no-update-lock-file --option sandbox true --no-link --print-out-paths)
    nix run .#browser-smoke --no-update-lock-file -- "$site" 2>&1 | tee "$evidence/site-browser.log"
    if [[ "$mode" == site ]]; then
      reference=$(nix build .#wasm-reference --no-link --no-update-lock-file --print-out-paths)
      nix hash path --type sha256 "$reference" | tee "$evidence/reference-nar.txt"
      nix run .#browser-smoke --no-update-lock-file -- "$reference" 2>&1 | tee "$evidence/reference-browser.log"
    fi
    ;;
compare)
    producer_run="${1:?Specify producer run}"
    producer_commit="${2:?Specify producer commit}"
    receipt_dir="$(realpath -m "${3:?Specify receipt directory}")"
    export EVIDENCE="$evidence"
python3 - <<'PY'
import os, pathlib, tarfile
for name in ("builder-a", "builder-b"):
    root=pathlib.Path(os.environ["EVIDENCE"])/name
    output=root/"output"
    output.mkdir()
    with tarfile.open(root/"output.tar") as archive:
        archive.extractall(output, filter="data")
PY
python3 nix/verify-outputs.py \
  "$evidence/builder-a" "$evidence/builder-b" \
  --package "$PACKAGE" --locks . --producer-run "$producer_run" --producer-commit "$producer_commit" \
  --receipt "$receipt_dir/verification.json" --report "$receipt_dir/difference.html"
python3 - "$receipt_dir/verification.json" <<'PY'
import json, sys
d=json.load(open(sys.argv[1]))
assert d["result"]=="pass"
assert not d["release_authorized"]
PY
    ;;
*) echo "Unknown verification mode: $mode" >&2; exit 2 ;;
esac
