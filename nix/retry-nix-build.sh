#!/usr/bin/env bash
# Only retry fixed-output download failures with explicit HTTP 429 evidence.
set -euo pipefail
log="${1:?Specify a log file}"
shift
test "$#" -gt 0
mkdir -p "$(dirname "$log")"
for attempt in 1 2 3 4 5; do
    if "$@" 2>&1 | tee "$log"; then
        cp "$log" "$log.attempt-$attempt"
        exit 0
    else
        status=$?
    fi
    cp "$log" "$log.attempt-$attempt"
    if [[ "$attempt" == 5 ]] ||
       ! grep -Eq 'curl: \(22\) The requested URL returned error: 429' "$log" ||
       ! grep -Eq 'error: cannot download .* from any mirror' "$log" ||
       grep -Eqi 'hash mismatch|BUILD FAILED' "$log"; then
        exit "$status"
    fi
    delay=$((60 * (1 << (attempt - 1))))
    echo "Dependency download rate-limited; retrying after $delay seconds." >&2
    sleep "$delay"
done
