#!/usr/bin/env bash
# Only retry fixed-output download failures with explicit HTTP 429 evidence.
set -euo pipefail
log="${1:?Specify a log file}"
shift
test "$#" -gt 0
mkdir -p "$(dirname "$log")"
for attempt in 1 2 3; do
    if "$@" 2>&1 | tee "$log"; then
        cp "$log" "$log.attempt-$attempt"
        exit 0
    else
        status=$?
    fi
    cp "$log" "$log.attempt-$attempt"
    if [[ "$attempt" == 3 ]] ||
       ! grep -Eq 'curl: \(22\) The requested URL returned error: 429' "$log" ||
       ! grep -Eq 'error: cannot download .* from any mirror' "$log" ||
       grep -Eqi 'hash mismatch|BUILD FAILED' "$log"; then
        exit "$status"
    fi
    echo "Dependency download rate-limited; retrying after $((45 * attempt)) seconds." >&2
    sleep "$((45 * attempt))"
done
