# CommonGround development instructions

- YouTrack COM is the source of truth for requirements and decisions. Reference COM issue IDs in branch names, commits and pull requests.
- Owner direction 2026-12-09 (COM-67, COM-63): begin disposable server development with native NixOS VM integration tests. Keep COM-75 catalogue maintenance and review requirements; no paid runtime, production deployment, real user data or real-child pilots are authorised. Backend changes require a review branch and PR; do not treat infrastructure test success as product safety or release approval.
- Keep Compose UI reusable in commonMain. Prefer state inputs and event callbacks, and keep fictional preview data separate. Keep standard Compose @Preview functions for IDE use; register existing previews in the ordinary Compose demonstration catalogue. Artboard is no longer a build requirement.
- Nix is the sole build definition. GitHub Actions executes Nix build targets and publishes verified outputs; network-enabled lock updates are separate from compilation. Do not assume a local Android SDK or Xcode is available. No additional paid infrastructure or design tools without approval.
- All preview data must be fictional. Never commit secrets, personal information, private research or real child data. Simulated permission states are not security enforcement.
- The owner explicitly authorises small direct commits to main for COM-75 documentation-only development. No pull request is required for these changes. Keep commits scoped and traceable with COM IDs; check builds and fix or revert failures. Do not bypass repository protections. Restore a review-based workflow before backend implementation or broader contributor access. Preserve existing mockups, public catalogue data and third-party attribution notices.
- Require native distribution, no Webpack/tooling tasks in production, browser smoke test, and separately verified interactions/accessibility. Never deploy from unreviewed candidate locks. Do not claim a Nix sandbox build until it succeeds.

- Prefer the pinned Nixpkgs package versions for all tooling, even when they differ from earlier versions. Avoid additional package-management frameworks and duplicate lockfiles. Missing upstream packages may use minimal native Nixpkgs builders and immutable source inputs; prefer contributing/reusing upstream packages when available.

- Commit reviewed dependency locks; normal builds never regenerate them. Prefer Nix binary substitution (Hestia in GitHub Actions, official Nixpkgs cache for upstream packages). Filter each package's source using native lib.fileset; only the final site embeds the overall Git commit. All native checks, including the reference, run on every production CI invocation; Nix decides whether to substitute or rebuild. Keep cache timings and no-cache fallbacks visible. Never include private data in CI caches.


- Keep Maven repository configuration minimal: Maven Central preferred, Google restricted to relevant groups, Plugin Portal fallback only where necessary. Reuse verified Gradle locks when changing only JS package management. Public catalogue data is exported by Sphinx-Needs, validated with native schema plus structural/parity guards during migration, and loaded as same-origin JSON using Kotlin serialization. No generated Kotlin catalogue. Time-dependent review checks run outside cached derivations.


- Both Kotlin/Wasm builds use only native fetchNpmDeps and gradle.fetchDeps. Do not reintroduce alternative package managers. Run all native flake checks in CI; Nix and Hestia decide whether outputs require rebuilding. Keep browser smoke, time-dependent review checks and reviewed-lock deployment gates.

- Define catalogue types, fields and links in catalogue/ubproject.toml, and complex schema rules in catalogue/schemas.json. Run native positive/negative schema fixtures before removing independent structural or validation safeguards. Keep a stable public JSON allowlist. Prefer an independent upstream Compose reference over an unverified local miniature.

- Sphinx-Needs is the sole record parser and schema validator. The remaining check_structure.py checks source-directory coverage, actual calendar dates, nonempty titles and dependency cycles using Sphinx's exported docname. Keep native negative fixtures and residual structure tests as independently cached flake checks.

- Use `nix run .#update-locks -- [all|web|reference] [--gradle-only]` for dependency maintenance. The updater uses the same Nix-filtered tracked working tree as compilation; add new build inputs to Git before recording. Advance immutable input revisions deliberately in flake.nix and reconcile with `nix flake lock` before recording. Production CI must never regenerate locks. Separate manual maintenance CI validates candidate locks and uploads a review artifact; no write token or deployment. Review and commit or submit a PR explicitly.

- Keep server integration tests on a dedicated CI workflow with native NixOS VM tests and pinned root flake inputs. Static Pages checks remain independent of VM execution. Reuse the same server module on future VPS hosts; keep host identity, disks, ingress and runtime secrets outside shared service definitions. Never expose raw Synapse or PostgreSQL publicly; the CommonGround authorisation gateway is required before external access.
