# Trixnity and Tor compatibility candidate (COM-60)

The original fixture is from [02af870](https://github.com/n-a-m-e/commonground/tree/02af870d6f928d58a6d26e86a02b015130bf0bbb/matrixProbe).
The previous [candidate run](https://github.com/n-a-m-e/commonground/actions/runs/48154772372)
recorded identical dependency candidates, compiled JVM/Wasm and executed the JVM tests,
but the browser failed with ExceptionInInitializerError. Its logs show Ktor core 3.5.2
and MockEngine 3.3.1. The new isolated candidate aligns both mock and OkHttp to 3.5.2
while retaining Trixnity 5.10.1; this is a hypothesis, not a confirmed fix.
Browser output records the failing phase and Kotlin cause chain.

The matrix scope of the root Gradle workspace contains only this test project.
The explicit Nix matrix-candidate target uses the native Gradle/npm builders.
The matrix-compatibility workflow records on two independent disposable checkouts,
compares the candidate locks, and validates the matched candidate in the Nix sandbox
and local-only Playwright. Candidate lock files temporarily replace the web locks
only in that disposable job; they are never committed or deployed. No automatic
approval or release is possible. A normal web/backend build excludes this project.

The JVM candidate uses Trixnity's injected Ktor OkHttp engine with explicit
loopback SOCKS, no redirects or direct fallback. Tests verify no direct socket
reaches a reachable local listener when the proxy is absent; a fixture SOCKS5
server verifies the unresolved hostname and returns rejection. A positive SOCKS
fixture also returns an actual HTTP Matrix response through the injected engine.
The pinned Nix Tor daemon is started with DisableNetwork=1; the client must fail
without reaching a direct listener both while the daemon runs and after shutdown.
These tests do not exercise a live Tor circuit, Tor bootstrap, client E2EE or production data.
Real Tor/tor-kmp lifecycle, positive routing, isolation, reconnect, and browser
TorJS support must be separately verified before production use.

Before adoption: review candidate dependencies and licenses; independently rebuild
actual candidate output; test two real fictional clients against a disposable
Synapse with encrypted rooms and persistent repositories; verify every target's
Tor-only transport. Never enable ordinary browser fetch as a Tor fallback.

## Browser initializer diagnosis

Run 48206938063 reached real Wasm execution and failed with `SerializationException: Serializer for class 'RoomMessageEventContent' is not found` during the versions phase despite Ktor alignment. Upstream v5.10.1 default mapping uses `messageOf<RoomMessageEventContent>` and already uses explicit serializers for several RTC types to avoid optimized-Wasm failures. Candidate repair enables the pinned Kotlin serialization compiler plugin in the consuming fixture and exercises both the explicit room message serializer and compiler-generated lookup before constructing the unchanged full default Matrix API client. This is a diagnostic/linkage repair hypothesis; it must pass the original browser checks and is not a verified upstream fix. No event mappings removed.

## Upstream adapters (candidate)

Use the existing tor-kmp `tor-ktor` engine on JVM/native targets, not a new transport implementation. The closed-Tor test injects the actual upstream engine into Trixnity and verifies no direct connection to a reachable loopback listener. Existing SOCKS positive and negative tests remain as controls until replacement evidence. The Maven 0.2.1 native binaries are candidate-only; the separate source-built JNI artifact is not yet wired into this SDK and production reproducibility is not established. tor-ktor does not target browser Wasm.

The browser uses the upstream Trixnity IndexedDB repository module and verifies account metadata survives reopening, then deletes the fictional record. No CommonGround Matrix database or media storage implementation. SQLDelight is for CommonGround records only. The full default Matrix mappings remain enabled; prior Wasm error advanced from RoomMessageEventContent to EncryptedMessageEventContent in run 48208497861, indicating multiple serializer reachability problems. Do not mask them by removing mappings.

## Standard browser candidate

Use the default Kotlin browser bundler (Webpack), following upstream Trixnity v5.10.1. The candidate retains full default event mappings, real IndexedDB and existing native Tor controls. Kotlin 2.5's `KotlinToolingSetupTask` supplies its embedded npm lock via `Npm.prepareTooling`; capture the actual resulting lock and prefetch it with native Nix tooling, then verify byte equality after offline replay. No custom import-map canonicalisation in this candidate. The previous bundler-free run 48210886214 timed out loading modules before Kotlin main; compare startup, full Matrix test outcomes, locked dependencies and output size. This is not yet a reproducibility comparison or approval of Webpack for the actual application.

The optional `live_tor` workflow input (or one-time `[verify-live-tor]` commit marker) runs a credential-free public Tor Project IsTor check and an unauthenticated Matrix versions call using the same upstream engine and source-built JNI. This intentionally network-enabled check runs outside the compilation sandbox, does not publish an IP or account information, and is not a DNS packet-capture or production network assurance. Positive public routing is inherently dependent on public service and Tor availability; failures block retirement, not an excuse to bypass offline checks. Existing offline SOCKS controls and closed-Tor tests stay until equivalent evidence is available.

JVM transport verification now executes first, using the same matrix source, native Gradle dependency cache and independently recorded candidate locks. The `matrix-jvm-candidate` override selects only JVM tests and route-probe staging; it does not invoke browser tooling. A successful native JVM check is required before the credential-free live route test; the browser check still runs if that live test fails. No new workflow, dependency lock, source fixture or transport implementation. Both candidates retain the existing required tests.
