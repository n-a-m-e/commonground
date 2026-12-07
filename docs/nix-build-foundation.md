# Nix-managed Kotlin/Gradle build foundation

Status: initial proof of concept, not yet verified. Existing Pages workflow remains authoritative.

## Upstream reference

Use the Nixpkgs Pkl package recipe (Pkl is a Kotlin/Java multi-project Gradle build) as the primary packaging pattern: https://github.com/NixOS/nixpkgs/blob/300bae71132bafa9129482de1f63f66e7dd22543/pkgs/by-name/pk/pkl/package.nix

Reuse the Nixpkgs Gradle setup hook and fetchDeps dependency collector rather than writing our own. Keep the current working Gradle 9.5.0, Java 17, Kotlin/Compose versions and Artboard tasks. The distribution checksum comes from https://gradle.org/release-checksums/. No external application source copied, no Pkl-specific patches or test exclusions.

## Bootstrap

The initial flake pins Nixpkgs by immutable commit. The empty deps.json is a bootstrap sentinel, not an accepted dependency lock. The separate read-only Nix workflow generates a candidate flake.lock and dependency lock, then attempts a sandboxed build. It cannot publish Pages or automatically accept new dependency hashes. Inspect/download the lock candidates and review them before committing. Do not include private repositories or credentials in dependency recording. The dependency updater is intentionally network-enabled; regular compilation must not be.

Local equivalent (Linux with Nix and flakes enabled):

    nix flake lock
    git add flake.lock
    nix build .#gradle-deps-update --out-link result-updater
    ./result-updater
    git add nix/compose-catalogue/deps.json
    nix build .#compose-catalogue --option sandbox true --print-build-logs

Check the resulting gallery and data. Kotlin/Wasm may need additional explicit Node/Yarn/npm inputs and offline cache handling; the first experiment deliberately exposes these gaps rather than bypassing sandboxing.

## Next milestones

Review and commit generated locks; validate fresh sandbox build using accepted locks only; extend Nix outputs to the source validator, Sphinx and combined site; modularise flake definitions and generate CI check matrix only once base builds are proven. Keep Gradle as Kotlin module manager; adopt Pkl-style shared Gradle convention plugins when multiple real modules exist. Existing documentation-first gate and backend gate stay in force.

## Owner-approved simplification (2026-12-07)

Direct fetchurl + linkFarm from native Yarn lock integrity replaces the temporary Hermeto mirror bootstrap. The manifest generator only interprets the standard lock and fails on unsupported non-registry dependencies. Kotlin tooling setup is rejected in production. Shared wasm-build.nix provides Nixpkgs Node, Yarn and Binaryen 133, pinned Gradle and existing Gradle dependency verification. Sphinx uses uv2nix because the required Sphinx-Needs version is not present in pinned Nixpkgs. Exact previous Python direct versions are retained in catalogue/pyproject.toml. All artifact builds and browser dependencies are now defined in Nix; GitHub Actions runs Nix, uploads and deploys. A one-time network-enabled lock update remains necessary: bash nix/update-locks.sh. Review and commit candidate locks before deployment; CI uploads candidates but never auto-commits them. Existing published Pages remains until reviewed locks and the new build pass. Browser smoke runs outside the build sandbox for loopback HTTP, with Nix-provided Playwright/Chromium. No claim of verification until CI succeeds.
Commands: nix build .#wasm-reference; nix build .#web; nix build .#documentation; nix build .#site; nix run .#browser-smoke -- result. Build output and lock generation are distinct.
