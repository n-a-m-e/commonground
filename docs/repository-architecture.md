# Repository architecture (COM-60)

CommonGround uses trunk-based development: main is the sole active development branch, one Gradle workspace and one root Nix flake. Commit small changes directly to main. Do not create permanent experimental branches or parallel applications.

- core/, shared/, webApp/, server/: product modules. Keep Kotlin unit and module-specific integration tests in standard Gradle test source sets.
- tests/: cross-module integration, browser/e2e, conformance, security and reproducibility verification. Keep small test-only fixtures here, with explicit isolation from distributed artifacts.
- nix/: package definitions, pinned build inputs and native service/host configuration.
- tools/: development, build and dependency-maintenance utilities; tests for a utility may stay beside it.
- catalogue/ and catalogue-tools/: living requirements and their validation/generation. docs/: technical explanations and historical research. Avoid duplicating authoritative decisions.
- .github/: orchestration of pinned build and test targets, not a second build system.

Experiments use explicit test targets in the existing workspace. Record the COM issue, question, success criteria, current evidence and review/exit criteria. Successful experiments become application functionality or regression tests; rejected experiments become documented findings. Unfinished product functionality stays excluded or disabled with fail-closed security boundaries. Keep existing verification until an equivalent replacement passes; never remove checks to make a release green.

Migration is incremental. Existing sqlProbe, wasm-reference and mixed nix scripts are temporary legacy locations pending verified replacements. Preserve reviewed locks, source filtering, third-party attribution and the mandatory production reproducibility gate. Do not introduce additional build frameworks or change dependency versions as part of a pure file move.
