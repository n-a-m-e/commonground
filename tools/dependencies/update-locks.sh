#!/usr/bin/env bash
# One native workspace dependency recorder. Candidates use disposable CI checkouts.
set -euo pipefail
usage() {
  echo "Usage: nix run .#update-locks -- [all|matrix|webpack] [--gradle-only]"
  echo "       nix run .#update-locks -- --check-source"
}
target=all
gradle_only=false
check_only=false
for arg in "$@"; do
    case "$arg" in
        all|matrix|webpack) target="$arg" ;;
        --gradle-only) gradle_only=true ;;
        --check-source) check_only=true ;;
        -h|--help) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
done
: "${CG_WORKSPACE_SRC:?Run through nix run .#update-locks}"
: "${CG_NPM_UPDATER:?Run through nix run .#update-locks}"
cd "$(git rev-parse --show-toplevel)"
paths=(server core shared webApp gradle build.gradle.kts settings.gradle.kts gradle.properties)
source="$CG_WORKSPACE_SRC"
attr=gradle-deps-update
if [[ "$target" == matrix ]]; then
    [[ "${CG_MATRIX_CANDIDATE:-}" == 1 && "${GITHUB_ACTIONS:-}" == true ]] || exit 2
    source="${CG_MATRIX_SRC:?Missing Matrix source}"
    paths=(tests/integration/matrix gradle build.gradle.kts settings.gradle.kts gradle.properties)
    attr=matrix-deps-update
elif [[ "$target" == webpack ]]; then
    [[ "${CG_WORKSPACE_CANDIDATE:-}" == 1 && "${GITHUB_ACTIONS:-}" == true ]] || exit 2
    attr=webpack-deps-update
fi
untracked="$(git ls-files --others --exclude-standard -- "${paths[@]}")"
if [[ -n "$untracked" ]]; then
    printf 'Untracked build inputs; add them to Git before recording:\n%s\n' "$untracked" >&2
    exit 1
fi
while IFS= read -r -d '' file; do
    if [[ -e "$file" || -L "$file" ]]; then
        cmp -- "$file" "$source/$file" || { echo "Nix source snapshot differs: $file" >&2; exit 1; }
    elif [[ -e "$source/$file" || -L "$source/$file" ]]; then
        echo "Nix source snapshot contains deleted file: $file" >&2
        exit 1
    fi
done < <(git ls-files -z -- "${paths[@]}")
if [[ "$check_only" == true ]]; then exit 0; fi
nix flake check --no-build --no-update-lock-file
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
if [[ "$gradle_only" == false ]]; then bash "$CG_NPM_UPDATER" "$target"; fi
nix build ".#$attr" --no-update-lock-file --out-link "$work/updater"
"$work/updater"
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert any(not k.startswith("!") for k in d); assert not any(x in json.dumps(d) for x in ("registry.yarnpkg.com","registry.npmjs.org","nodejs.org/dist")), "Unexpected tool/registry download in Maven lock"' nix/compose-catalogue/deps.json
git diff HEAD -- flake.lock nix/compose-catalogue/deps.json nix/compose-catalogue/npm
