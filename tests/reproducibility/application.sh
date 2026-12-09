#!/usr/bin/env bash
# Independent rebuilds of the actual application; no lock recording or release approval.
set -euo pipefail
mode="$1"
target="$2"
evidence="$(realpath -m "$3")"
mkdir -p "$evidence"
cd "$(git rev-parse --show-toplevel)"
hash_inputs() {
  sha256sum flake.lock gradle/libs.versions.toml \
    nix/compose-catalogue/deps.json nix/compose-catalogue/npm/package-lock.json \
    nix/compose-catalogue/npm/cache.hash
}
build() {
  nix build "$@" --no-update-lock-file --option sandbox true --max-jobs 2 --print-build-logs --no-link
}
# Retry only immutable dependency preparation when the upstream explicitly
# rate-limits. Never retry compilation, comparison or negative assertions.
prepare_dependencies() {
  local package="$1" kind attempt log
  local kinds=(mitmCache)
  if [[ "$package" != backend ]]; then kinds+=(npmCache); fi
  for kind in "${kinds[@]}"; do
    for attempt in 1 2 3; do
      log="$evidence/deps-$kind-attempt-$attempt.log"
      if build ".#$package.$kind" 2>&1 | tee "$log"; then break; fi
      if (( attempt == 3 )) || ! grep -Eq 'returned error: 429|HTTP[^[:cntrl:]]*429|Too Many Requests' "$log"; then
        return 1
      fi
      # Hash mismatch or a missing dependency is never a transient success.
      if grep -Eqi 'hash mismatch|returned error: 404' "$log"; then return 1; fi
      sleep "$((attempt * 30))"
    done
  done
}
case "$mode" in
  dependencies)
    # Populate only reviewed immutable dependency caches. This cannot build an
    # application output or issue an independent verification receipt.
    case "$target" in web|backend) ;; *) exit 2;; esac
    hash_inputs > "$evidence/inputs.txt"
    prepare_dependencies "$target"
    sha256sum -c "$evidence/inputs.txt"
    git diff --exit-code HEAD
    ;;
  build)
    case "$target" in web|web-conformance|backend|tor-native) ;; *) exit 2;; esac
    hash_inputs > "$evidence/inputs.txt"
    git rev-parse HEAD > "$evidence/commit.txt"
    if [[ "$target" != tor-native ]]; then prepare_dependencies "$target"; fi
    build ".#$target" 2>&1 | tee "$evidence/initial.log"
    # Nix --rebuild checks a new local build against the previous result;
    # it must not merely substitute a verified output.
    out=$(nix build ".#$target" --no-link --no-update-lock-file --print-out-paths)
    nix-store --dump "$out" > "$evidence/initial-output.nar"
    if ! build ".#$target" --rebuild --keep-failed 2>&1 | tee "$evidence/rebuild.log"; then
      if [[ -d "$out.check" ]]; then
        nix-store --dump "$out.check" > "$evidence/rebuild-output.nar"
        (cd "$out.check"; find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum) > "$evidence/rebuild-files.txt"
        nix shell github:NixOS/nixpkgs/300bae71132bafa9129482de1f63f66e7dd22543#diffoscope --command diffoscope --text "$evidence/local-diff.txt" --max-report-size 10000000 "$out" "$out.check" || true
      else
        echo 'No retained .check output; see rebuild log' > "$evidence/local-diff.txt"
      fi
      exit 1
    fi
    rm "$evidence/initial-output.nar"
    case "$target" in
      web) task=':webApp:compileKotlinWasmJs';;
      web-conformance) task=':sqlProbe:compileKotlinWasmJs';;
      backend) task=':server:compileKotlin';;
      tor-native) task=;;
    esac
    if [[ "$target" == tor-native ]]; then
      grep -F 'cargoBuildHook flags:' "$evidence/rebuild.log"
      grep -F 'tor-kmp native library loaded and JNI call returned 32 bytes' "$evidence/rebuild.log"
      test -s "$out/lib/libtorkmp.so"
    else
      grep -F "> Task $task" "$evidence/rebuild.log" | grep -vE 'UP-TO-DATE|SKIPPED|FROM-CACHE|NO-SOURCE'
    fi
    if [[ "$target" == web || "$target" == web-conformance ]]; then
      sed -n 's/^.*CG-WASM-STAGE /CG-WASM-STAGE /p' "$evidence/rebuild.log" | LC_ALL=C sort > "$evidence/wasm-stages.txt"
      grep -E 'CG-WASM-STAGE .*:compileProductionExecutableKotlinWasmJs ' "$evidence/wasm-stages.txt"
      grep -E 'CG-WASM-STAGE .*:compileProductionExecutableKotlinWasmJsOptimize ' "$evidence/wasm-stages.txt"
    fi
    out=$(nix build ".#$target" --no-link --no-update-lock-file --print-out-paths)
    nix hash path --type sha256 "$out" > "$evidence/nar-hash.txt"
    (cd "$out"; find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum) > "$evidence/files.txt"
    nix-store --dump "$out" > "$evidence/output.nar"
    if [[ "$target" == web ]]; then
      # The browser application requires its actual generated catalogue. Assemble
      # the real site on each builder and prove it contains the rebuilt web bytes.
      build .#site 2>&1 | tee "$evidence/site-build.log"
      build .#site --rebuild 2>&1 | tee "$evidence/site-rebuild.log"
      site=$(nix build .#site --no-link --no-update-lock-file --print-out-paths)
      (cd "$site"; sha256sum -c "$evidence/files.txt")
      nix hash path --type sha256 "$site" > "$evidence/site-nar-hash.txt"
      nix-store --dump "$site" > "$evidence/site.nar"
    fi
    sha256sum -c "$evidence/inputs.txt"
    git diff --exit-code HEAD
    ;;
  compare)
    case "$target" in web|web-conformance|backend|tor-native) ;; *) exit 2;; esac
    for builder in a b; do
      d="$evidence/builder-$builder"
      test "$(cat "$d/commit.txt")" = "$(git rev-parse HEAD)"
      hash_inputs | cmp - "$d/inputs.txt"
      if [[ "$target" == tor-native ]]; then
        grep -F 'cargoBuildHook flags:' "$d/rebuild.log"
        grep -F 'tor-kmp native library loaded and JNI call returned 32 bytes' "$d/rebuild.log"
      fi
      # Check the canonical archive itself before restoring and rehashing its contents.
      nix hash file --type sha256 "$d/output.nar" | cmp - "$d/nar-hash.txt"
      nix-store --restore "$d/output" < "$d/output.nar"
      nix hash path --type sha256 "$d/output" | cmp - "$d/nar-hash.txt"
      (cd "$d/output"; sha256sum -c ../files.txt)
      (cd "$d/output"; find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum) | cmp - "$d/files.txt"
    done
    if [[ "$target" == web || "$target" == web-conformance ]]; then
      diff -u "$evidence/builder-a/wasm-stages.txt" "$evidence/builder-b/wasm-stages.txt" > "$evidence/stage-diff.txt" || true
    fi
    if ! cmp "$evidence/builder-a/nar-hash.txt" "$evidence/builder-b/nar-hash.txt" || ! cmp "$evidence/builder-a/files.txt" "$evidence/builder-b/files.txt"; then
      diff -u "$evidence/builder-a/files.txt" "$evidence/builder-b/files.txt" > "$evidence/file-diff.txt" || true
      nix shell github:NixOS/nixpkgs/300bae71132bafa9129482de1f63f66e7dd22543#diffoscope --command diffoscope --text "$evidence/cross-builder-diff.txt" --max-report-size 10000000 "$evidence/builder-a/output" "$evidence/builder-b/output" || true
      exit 1
    fi
    # Verify the independently rebuilt bytes in a real browser before issuing a receipt.
    if [[ "$target" == web || "$target" == web-conformance ]]; then
      browser_args=()
      if [[ "$target" == web-conformance ]]; then browser_args+=(--sql-probe); fi
      for builder in a b; do
        d="$evidence/builder-$builder"
        browser_output="$d/output"
        if [[ "$target" == web ]]; then
          nix hash file --type sha256 "$d/site.nar" | cmp - "$d/site-nar-hash.txt"
          nix-store --restore "$d/site" < "$d/site.nar"
          nix hash path --type sha256 "$d/site" | cmp - "$d/site-nar-hash.txt"
          (cd "$d/site"; sha256sum -c ../files.txt)
          browser_output="$d/site"
        fi
        nix run .#browser-smoke --no-update-lock-file -- "$browser_output" "${browser_args[@]}" 2>&1 | tee "$evidence/browser-$builder.log"
      done
      if [[ "$target" == web ]]; then
        if ! cmp "$evidence/builder-a/site-nar-hash.txt" "$evidence/builder-b/site-nar-hash.txt"; then
          nix shell github:NixOS/nixpkgs/300bae71132bafa9129482de1f63f66e7dd22543#diffoscope --command diffoscope --text "$evidence/site-diff.txt" --max-report-size 10000000 "$evidence/builder-a/site" "$evidence/builder-b/site" || true
          exit 1
        fi
      fi
    fi
    python3 - "$target" "$evidence" <<'PY'
import hashlib, json, os, pathlib, subprocess, sys
target, directory = sys.argv[1:]
p=pathlib.Path(directory)
manifest = {
    "schema": 1, "package": target, "architecture": "x86_64-linux",
    "commit": subprocess.check_output(["git","rev-parse","HEAD"],text=True).strip(),
    "nar_hash": (p/"builder-a/nar-hash.txt").read_text().strip(),
    "inputs": (p/"builder-a/inputs.txt").read_text().splitlines(),
    "files": (p/"builder-a/files.txt").read_text().splitlines(),
}
if target == "web":
    manifest["site_nar_hash"] = (p/"builder-a/site-nar-hash.txt").read_text().strip()
manifest_bytes = (json.dumps(manifest, sort_keys=True, separators=(",", ":"))+"\n").encode()
(p/"candidate-manifest.json").write_bytes(manifest_bytes)
(p/"receipt.json").write_text(json.dumps({
    "package": target, "commit": subprocess.check_output(["git","rev-parse","HEAD"],text=True).strip(),
    "run": os.environ["GITHUB_RUN_ID"], "nar_hash": (p/"builder-a/nar-hash.txt").read_text().strip(),
    "inputs": (p/"builder-a/inputs.txt").read_text().splitlines(),
    "candidate_manifest_sha256": hashlib.sha256(manifest_bytes).hexdigest(),
    "result": "pass", "release_authorized": False
},indent=2)+"\n")
PY
    ;;
  negative)
    case "$target" in missing|tampered) ;; *) exit 2;; esac
    receipt="$4"
    package="${NEGATIVE_PACKAGE:-backend}"
    case "$package" in backend|web) lock=nix/compose-catalogue/deps.json;; *) exit 2;; esac
    hash_inputs > "$evidence/inputs.txt"
    python3 - "$receipt" "$evidence/inputs.txt" "$package" <<'PY'
import json, os, pathlib, subprocess, sys
d=json.load(open(sys.argv[1]))
assert d["package"]==sys.argv[3] and d["result"]=="pass" and not d["release_authorized"]
assert d["run"]==os.environ["GITHUB_RUN_ID"]
assert d["commit"]==subprocess.check_output(["git","rev-parse","HEAD"],text=True).strip()
assert d["inputs"]==pathlib.Path(sys.argv[2]).read_text().splitlines()
PY
    # Realise the complete known-good locked cache before removing one entry.
    # An unrelated Maven fetch outage is not evidence of rejection.
    prepare_dependencies "$package"
    build ".#$package" 2>&1 | tee "$evidence/baseline-build.log"
    out=$(nix build ".#$package" --no-link --no-update-lock-file --print-out-paths)
    test "$(nix hash path --type sha256 "$out")" = "$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["nar_hash"])' "$receipt")"
    cp "$lock" "$evidence/original.json"
    python3 - "$target" "$evidence" "$package" "$lock" <<'PY'
import json, pathlib, sys, tomllib
case, directory, package, lock=sys.argv[1:]
p=pathlib.Path(lock)
d=json.loads(p.read_text())
versions=tomllib.loads(pathlib.Path("gradle/libs.versions.toml").read_text())["versions"]
if package=="backend":
    v=versions["ktor"]
    artifact=f"ktor-server-netty-jvm-{v}"
    key=f"io/ktor#ktor-server-netty-jvm/{v}"
    extension="jar"
else:
    v=versions["composeMultiplatform"]
    artifact=f"runtime-wasm-js-{v}"
    key=f"org/jetbrains/compose/runtime/runtime-wasm-js/{v}/{artifact}"
    extension="klib"
repository=d["https://repo.maven.apache.org/maven2"]
entry=repository[key]
pathlib.Path(directory,"original-hash.txt").write_text(entry[extension]+"\n")
pathlib.Path(directory,"diagnostic.txt").write_text(artifact+"\n")
if case=="missing":
    del entry[extension]
    if not entry:
        del repository[key]
else:
    entry[extension]="sha256-47DEQpj8HBSa+/TImW+5JCeuQeRkm5NMpJWZG3hSuFU="
p.write_text(json.dumps(d,indent=1)+"\n")
PY
    cp "$lock" "$evidence/altered.json"
    if build "path:$PWD#$package" > "$evidence/negative.log" 2>&1; then
      echo 'Invalid dependency lock built successfully' >&2; exit 1
    fi
    diagnostic=$(cat "$evidence/diagnostic.txt")
    if [[ "$target" == tampered ]]; then
      grep -Ei 'hash mismatch in fixed-output derivation' "$evidence/negative.log" | grep -F "$diagnostic"
      grep -F 'sha256-47DEQpj8HBSa+/TImW+5JCeuQeRkm5NMpJWZG3hSuFU=' "$evidence/negative.log"
      grep -E 'got:' "$evidence/negative.log" | grep -F "$(cat "$evidence/original-hash.txt")"
    else
      grep -F "$diagnostic" "$evidence/negative.log"
      grep -Ei 'could not (find|resolve|download)|404|not found' "$evidence/negative.log"
      if grep -Eq 'error: cannot download .* from any mirror' "$evidence/negative.log"; then exit 1; fi
    fi
    ;;
  *) exit 2;;
esac
