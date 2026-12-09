# Development tools

Build utilities, dependency maintenance and release tooling belong here. Nix package and service definitions remain under nix/. Use the pinned toolchain and preserve reviewed dependency locks. See [repository architecture](../docs/repository-architecture.md).

`build/` contains the Wasm Gradle hook, import-map canonicalisation and its tests, SQL worker preparation and attribution, and one standard Gradle JUnit report checker (nonempty discovered suites and named security-critical cases, not fixed test counts). Nix definitions reference these tools directly.

`dependencies/record-candidate.sh` is shared by routine maintenance and the isolated Matrix workflow. It invokes the native lock updater, enforces the selected lock allowlist, and publishes a source-stamped patch and checksums; it never commits or deploys candidates.
