#!/usr/bin/env bash
# Network-enabled maintenance. Invoke via nix run .#update-locks.
set -euo pipefail
usage() {
  echo "Usage: nix run .#update-locks -- [all|web|backend|matrix|workspace|webpack] [--gradle-only]"
  echo "       nix run .#update-locks -- --check-source"
  echo "Change explicit upstream pins in flake.nix and run nix flake lock before refreshing dependency locks."
}
target=all
gradle_only=false
check_only=false
for arg in "$@"; do
    case "$arg" in
        all|web|backend|matrix|workspace|webpack) target="$arg" ;;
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
if [[ "$target" == webpack ]]; then
    [[ "${CG_WORKSPACE_CANDIDATE:-}" == 1 && "${GITHUB_ACTIONS:-}" == true ]] || exit 2
fi
if [[ "$target" == workspace ]]; then
    [[ "${CG_WORKSPACE_CANDIDATE:-}" == 1 && "${GITHUB_ACTIONS:-}" == true ]] || exit 2
    : "${CG_WORKSPACE_SRC:?Run through nix run .#update-locks}"
    workspace_paths=(server core shared webApp gradle build.gradle.kts settings.gradle.kts gradle.properties)
    test -z "$(git ls-files --others --exclude-standard -- "${workspace_paths[@]}")"
    while IFS= read -r -d '' file; do cmp -- "$file" "$CG_WORKSPACE_SRC/$file"; done < <(git ls-files -z -- "${workspace_paths[@]}")
fi
if [[ "$target" == matrix ]]; then
    [[ "${CG_MATRIX_CANDIDATE:-}" == 1 && "${GITHUB_ACTIONS:-}" == true ]] || { echo "Matrix recording is candidate-only CI; it temporarily replaces web locks in a disposable checkout" >&2; exit 2; }
    : "${CG_MATRIX_SRC:?Run through nix run .#update-locks}"
    matrix_paths=(tests/integration/matrix gradle build.gradle.kts settings.gradle.kts gradle.properties)
    test -z "$(git ls-files --others --exclude-standard -- "${matrix_paths[@]}")"
    while IFS= read -r -d '' file; do cmp -- "$file" "$CG_MATRIX_SRC/$file"; done < <(git ls-files -z -- "${matrix_paths[@]}")
fi
# Nix Git flakes include tracked working-tree files, not untracked files.
# Fail explicitly instead of silently omitting new dependency inputs.
paths=(core shared webApp gradle build.gradle.kts settings.gradle.kts gradle.properties)
if [[ "$target" == all || "$target" == web || "$target" == webpack || "$check_only" == true ]]; then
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
if [[ "$target" == all || "$target" == backend || "$check_only" == true ]]; then
    : "${CG_BACKEND_SRC:?Run through nix run .#update-locks}"
    backend_paths=(server core gradle/libs.versions.toml settings.gradle.kts build.gradle.kts gradle.properties)
    untracked="$(git ls-files --others --exclude-standard -- "${backend_paths[@]}")"
    if [[ -n "$untracked" ]]; then
        printf 'Untracked build inputs; add them to Git before recording:\n%s\n' "$untracked" >&2
        exit 1
    fi
    while IFS= read -r -d '' file; do
        if [[ -e "$file" || -L "$file" ]]; then
            cmp -- "$file" "$CG_BACKEND_SRC/$file" || {
                echo "Nix backend source snapshot differs from working tree: $file" >&2
                exit 1
            }
        elif [[ -e "$CG_BACKEND_SRC/$file" || -L "$CG_BACKEND_SRC/$file" ]]; then
            echo "Nix backend source snapshot contains deleted file: $file" >&2
            exit 1
        fi
    done < <(git ls-files -z -- "${backend_paths[@]}")
fi
if [[ "$check_only" == true ]]; then exit 0; fi
# Immutable upstream revisions are intentionally not advanced automatically.
# A changed pin must already have a matching flake.lock.
nix flake check --no-build --no-update-lock-file
targets=()
case "$target" in
    all) targets=(web backend) ;;
    *) targets=("$target") ;;
esac
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
for kind in "${targets[@]}"; do
    if [[ "$kind" == matrix ]]; then
        dir=nix/compose-catalogue
        attr=matrix-deps-update
    elif [[ "$kind" == webpack ]]; then
        dir=nix/compose-catalogue
        attr=webpack-deps-update
    elif [[ "$kind" == workspace ]]; then
        dir=nix/compose-catalogue
        attr=workspace-deps-update
    elif [[ "$kind" == backend ]]; then
        dir=nix/server
        attr=backend-deps-update
    else
        dir=nix/compose-catalogue
        attr=gradle-deps-update
    fi
    if [[ "$gradle_only" == false && "$kind" != backend ]]; then
        bash "$CG_NPM_UPDATER" "$kind"
    fi
    nix build ".#$attr" --no-update-lock-file --out-link "$work/updater"
    # Use the native recorder's default isolation locally. Hosted CI may
    # explicitly set USE_BWRAP=0 when its unprivileged namespaces are restricted.
    "$work/updater"
    python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert any(not k.startswith("!") for k in d); assert not any(x in json.dumps(d) for x in ("registry.yarnpkg.com","registry.npmjs.org","nodejs.org/dist")), "Unexpected tool/registry download in Maven lock"' "$(if [[ "$kind" == backend ]]; then echo "$dir/backend-deps.json"; else echo "$dir/deps.json"; fi)"
done
echo "Review the proposed lock changes before committing:"
git diff HEAD -- nix/server/backend-deps.json flake.lock nix/compose-catalogue/deps.json nix/compose-catalogue/npm
