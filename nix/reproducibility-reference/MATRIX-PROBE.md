# Trixnity Matrix SDK conformance

Owner approved adding Trixnity. Isolated branch COM-60-matrix-probe based on
a8b445704290295e0836f2d105f3d03265a8b204; no deployment or production messaging.

Pin de.connect2x.trixnity:trixnity-client 5.10.1 (published release, upstream
https://github.com/connect2x-de/trixnity/tree/v5.10.1). Inspected that tag's
MatrixClientServerApiClientFactory.create(baseUrl, httpClientEngine, ...)
and ServerApiClient.getVersions() APIs. High-level MatrixClient depends on the
client-server API and crypto abstractions; storage and concrete crypto driver
are separately selected. Do not add a second dependency catalogue or DI
framework to CommonGround; the SDK itself uses Koin internally.

The single temporary :matrixProbe module uses the full client SDK dependency
and Ktor MockEngine; it resolves the high-level SDK type and exercises real
low-level Matrix API code, response decoding, request path/host/method and
HTTP error propagation with an injected engine on JVM and bundler-free Wasm.
No real network, accounts, credentials or custom cryptography. Browser
Playwright restricts page requests to local assets. The test-only output
matrix-probe/ and JVM test marker are excluded from the site; existing SQL
and eight core tests still run. The whole high-level client is not initialized,
nor is its entire code necessarily linked into the Wasm output.

Reuse existing two independent native recorders, dependency cache and Nix
verification scripts, one workspace and one catalogue. Ktor mock uses existing
catalogue version initially; Trixnity transitive requirements may resolve
newer dependencies. Review actual resolved versions and target compatibility
before changing existing pins. Candidate-only workflow on this exact first
commit because connector has no workflow dispatch action; remove trigger
after independently matching and sandbox-validated lock adoption. Existing
reviewed lock bytes untouched. Do not merge with active baseline or change
expected output hash until evidence exists.

Next: check actual published variant and transitive toolchain requirements;
compare locked bytes; independently verify application and test outputs.
Select upstream Vodozemac/Libolm driver only after inspecting native/Wasm
packaging, then verify actual crypto and persistent repositories; temporary
local Synapse with two test clients and E2EE round trip; native tor-kmp and
TorJS integration via verified injected transport, fail closed. No claims of
E2EE, live network or production security from these offline API tests.
COM-75 documentation-first and COM-67 backend/paid runtime gates unchanged.

## Factory compile repair

Recorder B in 48153540845 resolved dependencies and reached actual Kotlin JVM compilation, but reported unresolved `MatrixClientServerApiClient.create` and consequent type errors. Inspected upstream v5.10.1 MatrixClientServerApiClient.kt again; its public MatrixClientServerApiClientImpl secondary constructor accepts baseUrl and httpClientEngine. Try that explicit constructor instead of companion factory dispatch. No dependency change, networking change or test relaxation. Published artifact compatibility remains subject to CI. Record candidates again independently, leave existing lock files unchanged until validation.
