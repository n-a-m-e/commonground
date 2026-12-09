# Repository architecture (COM-60)

CommonGround uses trunk-based development: main is the sole active development branch, one Gradle workspace and one root Nix flake. Commit small changes directly to main. Do not create permanent experimental branches or parallel applications.

- core/, shared/, webApp/, server/: product modules. Keep Kotlin unit and module-specific integration tests in standard Gradle test source sets.
- tests/: cross-module integration, browser/e2e, conformance, security and reproducibility verification. Keep small test-only fixtures here, with explicit isolation from distributed artifacts.
- nix/: package definitions, pinned build inputs and native service/host configuration.
- tools/: development, build and dependency-maintenance utilities; tests for a utility may stay beside it.
- catalogue/ and catalogue-tools/: living requirements and their validation/generation. docs/: technical explanations and historical research. Avoid duplicating authoritative decisions.
- .github/: orchestration of pinned build and test targets, not a second build system.

Experiments use explicit test targets in the existing workspace. Record the COM issue, question, success criteria, current evidence and review/exit criteria. Successful experiments become application functionality or regression tests; rejected experiments become documented findings. Unfinished product functionality stays excluded or disabled with fail-closed security boundaries. Keep existing verification until an equivalent replacement passes; never remove checks to make a release green.

Migration is incremental. The shared client data module is in `shared/data/` (temporary Gradle identity `:sqlProbe` preserves the npm lock). Its SQL schema and repository are shared Kotlin; JVM and browser conformance exercise them without connecting to a live service. It is not yet linked into the distributed UI; the current Note schema is a fictional local draft example, not an authoritative product schema. The independent wasm-reference remains pending verified replacement. Preserve reviewed locks, source filtering, third-party attribution and the mandatory production reproducibility gate. Do not introduce additional build frameworks or change dependency versions as part of a pure file move.

The backend and web now select the same root plugin script; filtered Nix source sets and explicit task targets still isolate application build inputs. The server runtime closure guard still prohibits Compose/Skia/SQLite packages. Keep the former backend script only until the locked independent rebuild and server VM checks confirm the shared-root replacement, then delete it. This is an incremental scope reduction, not a new convention-plugin framework.
