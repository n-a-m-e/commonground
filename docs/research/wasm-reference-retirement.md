# Wasm reference retirement coverage (COM-60)

The independent upstream reference was retained until actual application
replacement coverage was confirmed on one revision. Passing compilation alone does
not justify removing the independent control.

| Coverage | Actual application replacement | Acceptance |
| --- | --- | --- |
| Native pinned Gradle and npm, offline sandbox | web and web-conformance Nix packages, reviewed locks, lock immutability, no tooling downloads | Both clean builders pass |
| Kotlin/Wasm compilation and Binaryen | Actual local rebuild task markers, raw stage hashes, full file and NAR comparison | Both builders pass, matching bytes |
| Browser execution from subpath | Playwright on both independently rebuilt web artifacts | Both pass |
| SQLDelight browser worker and reactive query | Playwright on both independently rebuilt web-conformance artifacts | Both pass |
| Missing and tampered dependencies | Existing backend rejection plus new real Compose Wasm KLIB negative tests | All pass for same revision, no HTTP 429 counted as rejection |
| Candidate relocking | Explicit native Gradle and npm updater | Matching independent recordings and reviewed candidate; not inferred from cached builds |
| Upstream independent control | Retired after equivalent evidence | Historical Git revision and CI evidence retained |

Receipt issuance now requires browser execution for web packages. Production still
requires complete distributed site, all target platforms, service closure, security
and independent release verification per reproducible-releases.md. No production
approval or automatic reference removal follows from this audit.

## Latest evidence (2026-12-09)

Revision 8f60453, [48211964391](https://github.com/n-a-m-e/commonground/actions/runs/48211964391): all six builds, three comparisons and four missing/tampered negative cases passed, including assembled site NAR equality, browser execution of both sites and both SQLDelight artifacts. Independent web recording [48211964272](https://github.com/n-a-m-e/commonground/actions/runs/48211964272) initially had one recorder fail resolving Kotlin plugin 2.5.0; rerun requested and pending at review. Both recorders subsequently succeeded, matched, and passed sandbox/browser validation. Reviewed artifact 16243267346 (all SHA-256 checksums verified locally) contains the same npm lock and cache hash and a Maven lock patch consisting exclusively of removals of unused entries. No new lock adoption is necessary for retirement. Approved application locks remain unchanged. The active reference target, source pin, wrapper, patch and locks are removed. Historical evidence remains in Git. No production release authorised.
