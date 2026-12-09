#!/usr/bin/env bash
# Shared locked Matrix test. Network is used only for the explicit credential-free route probe.
set -euo pipefail
evidence="${1:?Evidence directory}"
mkdir -p "$evidence"
git rev-parse HEAD > "$evidence/commit.txt"
sha256sum flake.lock nix/compose-catalogue/deps.json > "$evidence/inputs.txt"
nix build .#matrix-candidate --no-update-lock-file --option sandbox true --print-build-logs --out-link result-jvm 2>&1 | tee "$evidence/jvm.log"
cp result-jvm/matrix-tests.txt "$evidence/"
nix hash path "$(readlink -f result-jvm)" > "$evidence/nar-hash.txt"
# Tor bootstrap and exit availability are external. Retry a timeout once in a
# fresh process/session; never waive successful Tor and Matrix verification.
for attempt in 1 2; do
  log="$evidence/live-tor-attempt-$attempt.log"
  if timeout 360 result-jvm/tor-route-probe/run 2>&1 | tee "$log"; then
    cp "$log" "$evidence/live-tor.log"
    break
  else
    status=("${PIPESTATUS[@]}")
    cp "$log" "$evidence/live-tor.log"
    if [[ "${status[1]}" != 0 || "$attempt" == 2 ]]; then exit 1; fi
    if [[ "${status[0]}" != 124 ]] && ! grep -Fq 'TimeoutCancellationException' "$log"; then exit 1; fi
    printf '%s\n' 'Live Tor timed out; retrying with a fresh session' >&2
  fi
done
sha256sum -c "$evidence/inputs.txt"
printf '%s\n' 'Development evidence only; release_authorized=false' > "$evidence/status.txt"
