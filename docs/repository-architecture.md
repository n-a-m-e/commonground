# Repository architecture (COM-60)

CommonGround uses trunk-based development: main is the sole active development branch, one Gradle workspace and one root Nix flake. Commit small changes directly to main. Do not create permanent experimental branches or parallel applications.

- core/, shared/, webApp/, server/: product modules. Keep Kotlin unit and module-specific integration tests in standard Gradle test source sets.
- tests/: cross-module integration, browser/e2e, conformance, security and reproducibility verification. Keep small test-only fixtures here, with explicit isolation from distributed artifacts.
- nix/: package definitions, pinned build inputs and native service/host configuration.
- tools/: development, build and dependency-maintenance utilities; tests for a utility may stay beside it.
- catalogue/ and catalogue-tools/: living requirements and their validation/generation. docs/: technical explanations and historical research. Avoid duplicating authoritative decisions.
- .github/: orchestration of pinned build and test targets, not a second build system.

Experiments use explicit test targets in the existing workspace. Record the COM issue, question, success criteria, current evidence and review/exit criteria. Successful experiments become application functionality or regression tests; rejected experiments become documented findings. Unfinished product functionality stays excluded or disabled with fail-closed security boundaries. Keep existing verification until an equivalent replacement passes; never remove checks to make a release green.

Migration is incremental. The shared client data module is in `shared/data/` (temporary Gradle identity `:sqlProbe` preserves the npm lock). Its SQL schema and repository are shared Kotlin; JVM and browser conformance exercise them without connecting to a live service. It is not yet linked into the distributed UI; the current Note schema is a fictional local draft example, not an authoritative product schema. The independent Wasm reference was retired after actual application conformance and independent relocking passed (runs 48211964391 and 48211964272 at 8f60453). Preserve reviewed locks, source filtering, third-party attribution and the mandatory production reproducibility gate. Do not introduce additional build frameworks or change dependency versions as part of a pure file move.

The backend and web now select the same root plugin script; filtered Nix source sets and explicit task targets still isolate application build inputs. The server runtime closure guard still prohibits Compose/Skia/SQLite packages. The former backend script was removed after both locked backend builds, comparison and server VM checks passed at ba9273a (48215671236, 48215671339). This is an incremental scope reduction, not a new convention-plugin framework.

The normal Gradle workspace now declares all application modules directly. One reviewed Maven lock and native cache are shared by client and backend, replacing the two scopes and duplicate maintenance paths. The Matrix test candidate retains its explicit isolation until it passes. Evidence: 48219183566; adopted at a067930.
