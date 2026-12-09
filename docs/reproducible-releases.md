# Mandatory reproducible production releases

Owner decision: 2026-12-09. Requirements: COM-60, COM-64, COM-67.

**Production release is blocked unless every artifact in its declared scope is independently reproducible.** This applies to every CommonGround platform and component, not only the web client.

## Scope and evidence

| Artifact | Acceptance evidence |
| --- | --- |
| Web app and static site | Identical complete distribution including HTML, JS, Wasm, fonts, assets and generated catalogue; deployed bytes match approved manifest |
| JVM server | Identical application distribution and dependency closure |
| Native clients | Identical target-specific unsigned payloads; verify relationship between signed distributed package and verified payload |
| Infrastructure | Identical declared NixOS system build and required closure artifacts; verify PostgreSQL, Synapse, Tor and other shipped components against immutable inputs and independent rebuild evidence |
| Database and documentation | Identical migration definitions, generated code, deterministic fictional fixtures and published documentation |
| Release tooling | Pinned, reproducibly verified tooling and immutable configuration |

A declared release inventory must cover all artifacts and target architectures being shipped, including transitive executable dependencies. Upstream independent reproducibility evidence may be reused only if it matches the exact source, target, configuration and artifacts being shipped; a pinned hash alone is not evidence of reproducibility. A missing or non-reproducible component blocks its release. Do not silently drop scope.

## Release gate

1. Identify immutable source revision, complete target inventory, reviewed locks, toolchain versions and build definitions.
2. Build the same target on at least two clean, independent builders. Allow hash-verified dependency inputs, but require actual recompilation of artifacts under test; a substituted application output, matching Nix store path or warm-cache build is not proof.
3. Compare full output bytes, NAR hashes and sorted file manifests as appropriate. Retain machine-readable receipts identifying source, target, input digests, build provenance and output digests. Preserve differences and diagnose using native Nix rebuild diagnostics and Diffoscope. Never hide a difference by ignoring executable files.
4. Require passing functional, security, dependency-integrity and release-readiness checks. Bind evidence to the exact release candidate, never reuse stale evidence.
5. Obtain independent release approval. Sign or notarise only verified payloads; preserve the verifiable relationship between unsigned payload and signed distribution. Verify the actual distributed/deployed artifacts against approved manifests using an independently trusted verification path.
6. Fail closed on missing evidence, failed tests, unsupported target or differing outputs. Production workflows must enforce these checks before accessing deployment/signing credentials or publishing a release; never use a manual bypass. Platform-specific signing limitations are not exemptions: if payload reproducibility cannot be demonstrated, that target is not eligible for production.

Separate runners under one CI operator are the initial verification baseline, not independent administrative trust. Stronger release provenance and independently controlled attestations remain development work. Runtime cryptographic keys, entropy, credentials, user data and live database contents are outside deterministic build scope and must not be made predictable.

## Current implementation and limits

The existing application-conformance workflow verifies selected application packages; it is not a production release gate. The initial run [48189675390](https://github.com/n-a-m-e/commonground/actions/runs/48189675390) failed web comparison and had missing SQLDelight dependencies. At revision 8f60453, run [48211964391](https://github.com/n-a-m-e/commonground/actions/runs/48211964391) passed all six independent builds, all three comparisons (including the assembled site and browser checks), and all four missing/tampered backend and Wasm dependency tests. These are historical same-revision development receipts; subsequent revisions require fresh evidence. Complete NixOS closure, native release targets, transitive reproducibility coverage and signed release attestations remain outstanding. No production release is eligible on that evidence.

The existing GitHub Pages site is a fictional development demonstration and public requirements catalogue, not the production service. Its ordinary cached build and smoke checks may continue, with preview artifacts clearly distinguished from release artifacts. No production deployment, signing, paid infrastructure or real-user operation is authorised by this policy. Before introducing production release workflows, implement and test the mandatory gate described above; this document does not claim that such automation already exists.

Native Tor uses the shared independent package matrix, with Cargo/JNI execution markers and full artifact/NAR verification. The Tor-specific comparison in run [48218164889](https://github.com/n-a-m-e/commonground/actions/runs/48218164889) passed. No release authority follows from this development receipt.

## Development scheduling

Full independent conformance is explicit (`workflow_dispatch` or `[verify-conformance]` on a matching source change), rather than repeated on every routine development edit. Run it for reviewed lock adoption, major build/security changes and every proposed release; require exact-revision evidence before release. Ordinary cached native checks, browser preview and server integration remain separate. No test assertions have been relaxed.
