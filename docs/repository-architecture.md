# Repository architecture (COM-60)

CommonGround uses trunk-based development: main is the sole active development branch, one Gradle workspace and one root Nix flake. Keep application-specific glue small; prefer native upstream APIs. See [development instructions](../AGENTS.md), [current build commands](nix-build-foundation.md) and [release policy](reproducible-releases.md).

- core/, shared/, webApp/, server/: product modules. Use standard Kotlin module source sets for tests.
- tests/: cross-module integration, browser/e2e, security and reproducibility tests; keep experimental fixtures out of distributed artifacts.
- nix/: package definitions, pinned build inputs and native service/host configuration.
- tools/: development and build maintenance; a utility's tests may stay beside it.
- catalogue/ and catalogue-tools/: canonical living public requirements and minimal validation/export. docs/: technical explanations and historical evidence.
- .github/: orchestration of pinned build and test targets, not a second build system.

Client and backend declare all normal modules in the root Gradle workspace and use the same reviewed Maven lock and native dependency cache; separate distribution tasks retain distinct runtime closures. The backend guard prohibits Compose/Skia/SQLite packages. The verified unified lock replaced the separate locks and scopes at a067930. The Matrix test module is now declared unconditionally; its dependency entries await verification and adoption through the existing full-workspace recorder. No extra permanent Maven lock or Gradle scope.

The client-local SQLDelight module is `shared/data/` (temporary Gradle identity `:sqlProbe` preserves the npm lock). Its fictional Note schema is now connected to a disposable application route (`#local-data`), sharing the same worker setup and repository as the compatibility test. The probe executable remains a separate conformance distribution; application assets contain only the required worker runtime. The browser worker is in-memory, not durable storage; CI verification pending. The separate `server/data/` candidate uses PostgreSQL-specific SQLDelight generated queries with the native NixOS peer-authenticated database. It is not yet linked to the Ktor runtime and shares the existing workspace recorder and server VM. Matrix persistence belongs to Trixnity; native Tor networking belongs to tor-kmp. Custom SOCKS transport was retired by owner direction at 695e47b; the prior native live route passed, and post-removal verification and target-specific privacy gates remain mandatory. Do not introduce direct network fallback.

Experiments have explicit questions, success/exit criteria and COM issues. Successful experiments become application functionality or regression tests; rejected experiments become historical findings. Keep unverified functionality isolated or disabled; retain equivalent verification before retiring safeguards. Preserve third-party attribution, public field allowlists and independent release gates. See [experiment history](research/experiment-history.md) and [upstream findings](research/upstream-integration-minimal-glue.md) for prior evidence.
