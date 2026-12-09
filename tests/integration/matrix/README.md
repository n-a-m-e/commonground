# Trixnity compatibility fixture (COM-60)

Source preserved from the historical [COM-60-matrix-probe commit 02af870](https://github.com/n-a-m-e/commonground/tree/02af870d6f928d58a6d26e86a02b015130bf0bbb/matrixProbe). The JVM and Wasm fixture checks real Trixnity low-level Matrix API request/response and error handling via an injected Ktor MockEngine. No credentials, real network, high-level client initialization, encryption, or production messaging is exercised.

**Not active in the main Gradle workspace yet.** This is a quarantined migration input, not a passing regression test. The previous [candidate recording run](https://github.com/n-a-m-e/commonground/actions/runs/48154772372) failed; the browser initialization reported ExceptionInInitializerError. Do not include this fixture in the product graph, enable runtime Matrix transport, or adopt candidate locks on this evidence.

Activation requirements:
- Reuse the root version catalogue (previous candidate: Trixnity 5.10.1, Ktor MockEngine aligned with the reviewed dependency graph).
- Include this project only in a test scope of the single Gradle workspace, with a native Nix recording/build target and separately reviewed locks.
- Execute both JVM test methods and require the browser success marker under local-only Playwright networking; diagnose startup failure without weakening the test.
- Independently rebuild on two clean runners and reconcile existing web/backend locks and coverage before enabling in routine conformance. Keep the fixture out of preview/release artifacts.
- Separately verify two real test clients against disposable Synapse, including E2EE and persistent client repositories, before runtime adoption.

The original source and build configuration are retained byte-for-byte in this directory; its Gradle aliases are intentionally not activated until reviewed.
