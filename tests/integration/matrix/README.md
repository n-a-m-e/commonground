# Trixnity and upstream Tor compatibility candidate (COM-60)

The candidate uses Trixnity's existing Matrix API and IndexedDB repositories, with the upstream tor-kmp `TorEngine` from `tor-ktor` for native/JVM networking. No custom SOCKS transport, direct-network fallback, separate Tor daemon, or CommonGround Matrix database is maintained. Matrix remains an isolated Gradle scope until its dependencies and integration are verified; no normal application uses this candidate yet.

## Verification

The explicit Matrix workflow independently records candidate locks twice, compares the bundles, then builds the JVM-only candidate with the source-built JNI library and required named tests. It checks the exact native library bytes used by the upstream loader and a real JNI call. Closed Tor must reject requests to a reachable loopback listener, for both numeric and hostname destinations, without direct connections. These checks do not prove absence of every DNS leak or establish circuit isolation.

Every explicit candidate run also requires a credential-free live route probe through the upstream engine: Tor Project IsTor and Trixnity's unauthenticated public Matrix versions call. It does not print the exit IP. It runs outside the compilation sandbox. Browser compatibility is tested separately with standard Kotlin Webpack and the upstream IndexedDB repository module; no ordinary browser fetch is approved as a Tor fallback.

Owner directed retirement of the experimental custom SOCKS implementation on 2026-12-09 before positive upstream live routing had been verified. The old fixture and its SOCKS-specific controls remain in [historical Git revision 134ba89](https://github.com/n-a-m-e/commonground/tree/134ba89d22c19040ff84dcdccc1bc6836c49b65d/tests/integration/matrix). They are not tests of the replacement engine. Equivalent positive routing, DNS privacy, circuit isolation, failure/reconnect behaviour and target-specific independent reproducibility remain mandatory release gates; no release or deployment is authorized. No approved production dependency lock has changed.

Browser history: bundler-free optimized Wasm previously failed serializer initialization (RoomMessageEventContent and EncryptedMessageEventContent); standard Webpack was blocked by nested Git-based Karma dependency installation. Retain complete Matrix event mappings, real persistence and browser tests. See [upstream integration research](../../../docs/research/upstream-integration-minimal-glue.md).
