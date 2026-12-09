#!/usr/bin/env bash
# Measure the Nix plan (includes cache lookup) and actual elapsed build time.
set -euo pipefail
label="${1:?label required}"
target="${2:?flake target required}"
link="${3:?output link required}"
start=$(date +%s)
plan=$(mktemp)
trap 'rm -f "$plan"' EXIT
nix build "$target" --dry-run --no-update-lock-file --option sandbox true 2>&1 | tee "$plan"
plan_seconds=$(( $(date +%s) - start ))
start=$(date +%s)
nix build "$target" --no-update-lock-file --option sandbox true --print-build-logs --out-link "$link"
elapsed=$(( $(date +%s) - start ))
printf '%s: plan=%ss build=%ss output=%s\n' "$label" "$plan_seconds" "$elapsed" "$(readlink -f "$link")"
if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
    {
        printf '| %s | %s | %s | `%s` |\n' "$label" "$plan_seconds" "$elapsed" "$(basename "$(readlink -f "$link")")"
    } >> "$GITHUB_STEP_SUMMARY"
fi
