#!/usr/bin/env bash
# One candidate recording boundary for ordinary and experimental dependency maintenance.
# Must run in a clean disposable CI checkout; no Git writes or deployment.
set -euo pipefail
target="${1:?Specify dependency target}"
destination="$(realpath -m "${2:?Specify candidate output directory}")"
gradle_only="${3:-false}"
cd "$(git rev-parse --show-toplevel)"
git diff --exit-code HEAD
case "$gradle_only" in true|false) ;; *) exit 2;; esac
web=(nix/compose-catalogue/deps.json nix/compose-catalogue/npm/package-lock.json nix/compose-catalogue/npm/cache.hash)
reference=(nix/wasm-reference/deps.json nix/wasm-reference/npm/package-lock.json nix/wasm-reference/npm/cache.hash)
backend=(nix/server/backend-deps.json)
case "$target" in
  matrix|web) locks=("${web[@]}");;
  backend) locks=("${backend[@]}");;
  reference) locks=("${reference[@]}");;
  all) locks=("${web[@]}" "${reference[@]}" "${backend[@]}");;
  *) exit 2;;
esac
args=("$target")
if [[ "$gradle_only" == true ]]; then args+=(--gradle-only); fi
nix run .#update-locks --no-update-lock-file -- "${args[@]}"
# Accept changes only to the selected reviewed-lock candidates. Never flake.lock
# or application files. No source-specific duplication in workflow YAML.
while IFS= read -r -d '' changed; do
  found=false
  for lock in "${locks[@]}"; do
    if [[ "$lock" == "$changed" ]]; then found=true; break; fi
  done
  [[ "$found" == true ]] || { echo "Unexpected change: $changed" >&2; exit 1; }
done < <(git diff --name-only -z HEAD)
mkdir -p "$destination"
git rev-parse HEAD > "$destination/commit.txt"
git diff HEAD -- "${locks[@]}" > "$destination/dependency-locks.patch"
for lock in flake.lock "${locks[@]}"; do
  git ls-files --error-unmatch "$lock" >/dev/null
  test -s "$lock"
  mkdir -p "$destination/$(dirname "$lock")"
  cp "$lock" "$destination/$lock"
done
(cd "$destination"; sha256sum flake.lock "${locks[@]}" > candidate-sha256.txt)
