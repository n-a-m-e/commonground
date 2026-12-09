# Upstream integration: current decisions and removal conditions (COM-60, COM-61, COM-75)

CommonGround should contain application-specific glue, not replacements for upstream networking, persistence, packaging or verification. This page describes current decisions. Earlier experiments and evidence are preserved in [Git history](https://github.com/n-a-m-e/commonground/blob/febd4480ed93a261c6f7392c8a4ec8e955051edd/docs/research/upstream-integration-minimal-glue.md) and YouTrack.

## Communication and data

- [Trixnity v5.10.1](https://github.com/connect2x-de/trixnity/tree/v5.10.1) owns Matrix protocol state, encryption and persistence. Use its upstream repositories; never duplicate Matrix persistence in CommonGround SQLDelight. Keep media content outside Matrix; authorised recipients obtain encrypted file references and keys via E2EE events.
- [tor-kmp 991d6c0](https://github.com/AndroidPoet/tor-kmp/tree/991d6c0adef6a61d46f90848088fd748336cdcb4) provides the native engine. [48228803904](https://github.com/n-a-m-e/commonground/actions/runs/48228803904) passed source-built JNI, closed-engine tests and actual public Matrix routing after custom SOCKS removal. DNS privacy, circuit isolation, reconnect and target-specific independent verification remain release gates. No ordinary network fallback.
- Native Matrix uses a reusable native connection entry point in shared/communication, exercised by the existing live route and closed-Tor tests. It is not yet consumed by a native app and does not implement authenticated messaging. The unified lock from run [48250795690](https://github.com/n-a-m-e/commonground/actions/runs/48250795690) was adopted at f7130a7 after successful dual recording, application tests, native and live Tor checks. The high-level MatrixClient lifecycle now uses the same Tor engine scope with caller-supplied upstream repository, media and crypto modules. A separate disposable VM fixture exercises authenticated SDK private-room send, sync, duplicate transaction, outsider rejection and persisted event retrieval. It is plaintext fictional transport evidence only, not E2EE or authorisation-gateway evidence; the fixture-only loopback engine is never a native fallback. New fixture dependency recording and validation are required. [48246782119](https://github.com/n-a-m-e/commonground/actions/runs/48246782119) matched independent recordings and passed native JVM tests but failed live Tor on timeout; do not adopt that candidate. Retry a timeout once with a fresh Tor process, retain both attempt logs and require a successful route and Matrix response. Re-record on the current workspace before adoption. Prefer existing Trixnity services over generic wrappers.
- [Trixnity Messenger](https://github.com/connect2x-de/trixnity-messenger) offers higher-level reactive models and explicit engine injection but is AGPLv3/commercial; licensing is undecided and media-related functionality needs review. Do not add it yet.
- Browser Matrix is disabled. Both standard Webpack and bundler-free candidates failed at EncryptedMessageEventContent serializer initialization. Inactive fixtures and tooling were retired; historical code at febd448. Restore full browser mapping and persistence tests only when upstream support is established; do not enable direct-network fallback.
- SQLDelight owns CommonGround local structured data, not Matrix protocol data. The existing shared/data module now supplies the fictional application route (`#local-data`) and the compatibility harness via one browser driver factory. No new database framework or server authority; browser data is disposable. Application smoke and existing worker conformance must pass before claiming verified integration.

## Build and verification

- One root Gradle workspace, native Nixpkgs gradle.fetchDeps and fetchNpmDeps, reviewed manifests, separate runtime distributions. Complete native Matrix lock validation before adoption. Ordinary cached checks remain mandatory. Independent conformance is explicitly requested; no production release without exact-revision independent evidence.
- Use standard Gradle application distributions; keep only the pinned JVM wrapper and runtime closure assertions. Verify server startup/recovery and independent payload equality before declaring replacement proven.
- [Lila](https://github.com/nix-community/lila) is an upstream independent-builder attestation system, not a drop-in replacement for functional release gates. Its Rust build/diff hooks use Nix C interfaces (including patched Nix), sign output fingerprints and POST to an authenticated aggregation service. Its rebuilder requests work from server evaluations. The fingerprint is version;output path;NAR hash;size;references. Reuse native Nix path-info metadata and evaluate compatible signed attestations when independent administrative builders exist. Do not deploy a collector or import patched Nix merely to replace local CI receipts. Preserve same-revision functional and negative evidence, full-byte comparison, and no release authority. Current receipts are unsigned development evidence only.
- [48231104453](https://github.com/n-a-m-e/commonground/actions/runs/48231104453) passed all eight independent builds, four comparisons and four negative tests; [48231104697](https://github.com/n-a-m-e/commonground/actions/runs/48231104697) passed full server VM. Evidence is historical and revision-specific.

## Temporary upstream workarounds

| Workaround | Why retained | Removal condition |
| --- | --- | --- |
| Kotlin import-map canonicalisation | Unspecified mapping iteration order | Pinned upstream generates deterministic mappings; repeat independent builds and actual browser test |
| SQLDelight worker adaptation | Classic-script loading and relative Wasm asset path | Upstream worker supports bundler-free subpath execution; repeat worker persistence/transaction tests |
| Sphinx-Needs deterministic wrapper IDs | Random UUID4 made generated HTML differ | Upstream deterministic identifiers; repeat full site comparison |
| Sphinx validation timing report exclusion | Runtime throughput is not distributable content | Upstream stable report or native separate diagnostic output; preserve zero-warning validation |
| Kotlin Node/Binaryen setup | Prevent unmanaged tool downloads | Upstream preinstalled-toolchain configuration covers all existing tasks; confirm sandbox with no downloads |

Prefer upstream fixes to expanding downstream patches. Do not weaken tests or normalise runtime cryptographic randomness.

## Documentation

Sphinx-Needs is canonical. Keep the public allowlist and current Compose presentation until the owner approves retiring that interface. Consider native Sphinx-Test-Reports JUnit import only for redacted fictional results tied to exact revisions. CodeLinks at the pinned version does not declare Kotlin grammar support, so use explicit source links instead of adding another parser.
