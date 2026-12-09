# Current Nix build foundation (COM-60)

Nixpkgs supplies the pinned Gradle/JDK/Node/Binaryen toolchain, native gradle.fetchDeps and fetchNpmDeps, NixOS services and sandboxed package builds. One root flake and one Gradle workspace. Keep native source filesets and reviewed dependency locks; no production deployment or release follows from development success.

## Commands

- `nix flake check --no-update-lock-file --option sandbox true`: ordinary checks.
- `nix build .#web`, `nix build .#site`, `nix build .#documentation`: application and public catalogue.
- `nix build .#web-conformance`, `nix build .#backend`, `nix build .#tor-native`: actual test and native packages.
- `nix build .#server-integration`, `nix build .#backend-integration`: disposable native NixOS VMs (KVM).
- `nix run .#browser-smoke -- result`: real browser smoke against assembled site.
- `nix run .#update-locks -- [all] [--gradle-only]`: explicit network-enabled maintenance, not compilation. Review candidate locks before adoption. Matrix candidates use isolated CI only.
- `nix run .#review-dates -- --as-of YYYY-MM-DD`: time-dependent review check.

## Evidence and history

Actual web, SQLDelight and backend independent builds, comparisons, browser and missing/tampered dependency checks passed at 8f60453 in [48211964391](https://github.com/n-a-m-e/commonground/actions/runs/48211964391). Independent web relocking and sandbox/browser checks passed at the same revision in [48211964272](https://github.com/n-a-m-e/commonground/actions/runs/48211964272). The separate upstream Wasm reference is retired; see [retirement coverage](research/wasm-reference-retirement.md). Native Tor pure-flake independent rebuilds passed [48214506953](https://github.com/n-a-m-e/commonground/actions/runs/48214506953). Backend shared-root Gradle builds, comparison and server VM checks passed at ba9273a. Earlier Yarn, uv2nix, cache timing and bootstrap instructions are historical and no longer runnable: see [pre-retirement build history](https://github.com/n-a-m-e/commonground/blob/ba9273aaf7d6a562eb05e439b5f18a99cf6bbfdd/docs/nix-build-foundation.md) and [experiment history](research/experiment-history.md).

The documentation build uses pinned Nixpkgs Python packages and minimal native recipes for missing Sphinx-Needs dependencies. The public catalogue allowlist and independent release policy remain mandatory. See [release policy](reproducible-releases.md).

Native Tor now uses the same independent conformance workflow as the application: two independent Cargo/JNI rebuilds and full artifact rehash/comparison, successful Tor-specific comparison in [48218164889](https://github.com/n-a-m-e/commonground/actions/runs/48218164889). The old standalone workflow and script were retired. This is not live Matrix routing verification.

Unified workspace lock adopted from verified candidate run [48219183566](https://github.com/n-a-m-e/commonground/actions/runs/48219183566), artifact 16246056171, SHA-256 `46bdb9ede327b1dcae9a20d7cbee53074fd1b225412727cba56abc393b229233`. Both recorders matched and all three distributions passed sandbox builds and forced rebuilds, browser tests and backend runtime closure assertions. Client/backend use the same source snapshot, Maven lock and native Maven cache; runtime closures are distinct. Only the isolated Matrix candidate scope remains. New revision requires independent regression verification.
