# COM-60: native Nixpkgs Gradle comparison

Experimental only. Production Pages, its dependency locks and application functionality are unchanged.

The source-only input is the unchanged upstream Kotlin JVM/multiplatform fixture at [7218ea9](https://github.com/nix-purifiers/gradle-purifier/tree/7218ea9ffdf675f3bd331986421fbafae29b54ef/tests/fixtures/kotlin-app) (MIT; upstream license retained with source). Gradle Purifier's builder is not imported. Its previous conformance run passed all eight jobs: https://github.com/n-a-m-e/commonground/actions/runs/47837432752.

This experiment uses the same fixture, Gradle 9.1.0 (hash from upstream fixture lock), JDK 21 and CommonGround's existing pinned Nixpkgs revision. Exact JDK patch versions and packaging may differ from the upstream builder. Compare each implementation's own independent outputs, not whole NAR hashes between differently packaged implementations.

The initial empty deps.json is a recording sentinel, not an approved lock. The branch-only workflow records candidate flake.lock and deps.json with the official updater, runs two independent sandboxed builds and forced rebuilds, compares output and individual file hashes, and separately records a fresh manifest to test byte equality. Candidate locks require explicit review before adoption. No deployment or automatic commit. The build includes tests, application execution, library class checks and immutable Maven publications; mutable Maven local indices are excluded.

Remaining acceptance work: review candidate locks, test missing/tampered inputs and controlled update, diagnose any mismatched artifacts (Diffoscope), compare complexity and maintenance, and only then extend the fixture with Ktor, Compose, SQLDelight and Wasm/npm. No permanent Gradle Purifier dependency or production builder change is authorised by this experiment.
