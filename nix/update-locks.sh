#!/usr/bin/env bash
# Network-enabled maintenance. Invoke via nix run .#update-locks.
set -euo pipefail
usage() {
  echo "Usage: nix run .#update-locks -- [all|web|reference|split] [--gradle-only]"
  echo "       all = both Wasm targets; split = JVM reference (Maven only)"
  echo "       nix run .#update-locks -- --check-source"
  echo "Change explicit upstream pins in flake.nix and run nix flake lock before refreshing dependency locks."
}
target=all
gradle_only=false
check_only=false
for arg in "$@"; do
    case "$arg" in
        all|web|reference|split) target="$arg" ;;
        --gradle-only) gradle_only=true ;;
        --check-source) check_only=true ;;
        -h|--help) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
done
: "${CG_WEB_SRC:?Run through nix run .#update-locks}"
: "${CG_NPM_UPDATER:?Run through nix run .#update-locks}"
repo="$(git rev-parse --show-toplevel)"
cd "$repo"
# Nix Git flakes include tracked working-tree files, not untracked files.
# Fail explicitly instead of silently omitting new dependency inputs.
paths=(core shared webApp sqlProbe matrixProbe gradle build.gradle.kts settings.gradle.kts gradle.properties)
if [[ "$target" == split && "$check_only" == false ]]; then
    paths=(nix/reproducibility-reference/split-project gradle)
    untracked="$(git ls-files --others --exclude-standard -- "${paths[@]}")"
    if [[ -n "$untracked" ]]; then
        printf 'Untracked build inputs; add them to Git before recording:\n%s\n' "$untracked" >&2
        exit 1
    fi
fi
if [[ "$target" == all || "$target" == web || "$check_only" == true ]]; then
    untracked="$(git ls-files --others --exclude-standard -- "${paths[@]}")"
    if [[ -n "$untracked" ]]; then
        printf 'Untracked build inputs; add them to Git (git add -N is sufficient) before recording:\n%s\n' "$untracked" >&2
        exit 1
    fi
    while IFS= read -r -d '' file; do
        if [[ -e "$file" || -L "$file" ]]; then
            cmp -- "$file" "$CG_WEB_SRC/$file" || {
                echo "Nix source snapshot differs from working tree: $file" >&2
                exit 1
            }
        elif [[ -e "$CG_WEB_SRC/$file" || -L "$CG_WEB_SRC/$file" ]]; then
            echo "Nix source snapshot contains deleted file: $file" >&2
            exit 1
        fi
    done < <(git ls-files -z -- "${paths[@]}")
    echo "Nix web source matches the tracked working tree."
fi
if [[ "$check_only" == true ]]; then exit 0; fi
# Immutable upstream revisions are intentionally not advanced automatically.
# A changed pin must already have a matching flake.lock.
nix flake check --no-build --no-update-lock-file
targets=()
case "$target" in
    all) targets=(reference web) ;;
    *) targets=("$target") ;;
esac
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
for kind in "${targets[@]}"; do
    if [[ "$kind" == split ]]; then
        # Preserve the native updater's verified path-flake/lazy-source preparation.
        git ls-files --error-unmatch flake.lock nix/reproducibility-reference/deps.json
        nix flake archive --no-update-lock-file "path:$PWD"
        nix build "path:$PWD#update-split-deps" --no-update-lock-file --out-link "$work/updater"
        "$work/updater"
        python3 "${CG_LOCK_CHECK:?Missing shared lock validation}" nix/reproducibility-reference/deps.json
        continue
    elif [[ "$kind" == reference ]]; then
        dir=nix/wasm-reference
        attr=wasm-reference-deps-update
    else
        dir=nix/compose-catalogue
        attr=gradle-deps-update
    fi
    if [[ "$gradle_only" == false ]]; then
        bash "$CG_NPM_UPDATER" "$kind"
    fi
    nix build ".#$attr" --no-update-lock-file --out-link "$work/updater"
    # Use the native recorder's default isolation locally. Hosted CI may
    # explicitly set USE_BWRAP=0 when its unprivileged namespaces are restricted.
    "$work/updater"
    python3 "${CG_LOCK_CHECK:?Missing shared lock validation}" "$dir/deps.json" --npm-dir "$dir/npm"
done
echo "Review the proposed lock changes before committing:"
git diff HEAD -- flake.lock nix/wasm-reference/deps.json nix/wasm-reference/npm nix/compose-catalogue/deps.json nix/compose-catalogue/npm nix/reproducibility-reference/deps.json
