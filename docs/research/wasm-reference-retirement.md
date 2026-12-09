# Wasm reference retirement coverage (COM-60)

The independent upstream reference is intentionally retained until actual application
replacement coverage is confirmed on one revision. Passing compilation alone does
not justify removing the independent control.

| Coverage | Actual application replacement | Acceptance |
| --- | --- | --- |
| Native pinned Gradle and npm, offline sandbox | web and web-conformance Nix packages, reviewed locks, lock immutability, no tooling downloads | Both clean builders pass |
| Kotlin/Wasm compilation and Binaryen | Actual local rebuild task markers, raw stage hashes, full file and NAR comparison | Both builders pass, matching bytes |
| Browser execution from subpath | Playwright on both independently rebuilt web artifacts | Both pass |
| SQLDelight browser worker and reactive query | Playwright on both independently rebuilt web-conformance artifacts | Both pass |
| Missing and tampered dependencies | Existing backend rejection plus new real Compose Wasm KLIB negative tests | All pass for same revision, no HTTP 429 counted as rejection |
| Candidate relocking | Explicit native Gradle and npm updater | Matching independent recordings and reviewed candidate; not inferred from cached builds |
| Upstream independent control | Existing wasm-reference target remains | Explicitly decide whether control remains useful after comparable evidence |

Receipt issuance now requires browser execution for web packages. Production still
requires complete distributed site, all target platforms, service closure, security
and independent release verification per reproducible-releases.md. No production
approval or automatic reference removal follows from this audit.
