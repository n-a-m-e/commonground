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

## Native Nixpkgs preference (owner approved 2026-12-07)
This supersedes the uv2nix section above. Remove uv2nix, pyproject.nix, pyproject-build-systems, uv and Python-specific lock/requirements manifests. Sphinx 9.1.0, MyST 5.1.0-unstable and other available Python libraries are taken directly from the pinned Nixpkgs package set. Sphinx-Needs and its four missing dependencies are not in the inspected package set; maintain only the small native buildPythonPackage definitions in nix/documentation.nix. The Sphinx-Needs source-only input is pinned to 997455ebddbf07674c74b04c8e29fb6b400f1efc, whose declared jsonschema-rs range includes Nixpkgs 0.63.2 (the 9.3.0 release did not). This preserves requirements, links and needs.json validation rather than replacing the documentation system. Two missing libraries use upstream hash-pinned wheels, including the Linux x86_64 ABI3 MiniJinja binding; no pip/uv runtime or separate package resolver. All other Python dependencies come from Nixpkgs. Actual documentation build must pass before deployment. Source-only inputs are not additional build frameworks. Once upstream Nixpkgs provides these libraries, remove local definitions. 

## Cache and lock promotion (2026-12-07)
The native Nixpkgs-only documentation integration passed in run 47739591074, with 104 features / 163 records, zero schema warnings, and browser validation. Its artifact 16025953541 was downloaded and reviewed: flake inputs match the pinned source revisions, Gradle lockfiles contain 243 reference and 214 web coordinate entries, and both Yarn lockfiles contain the same @js-joda/core 3.2.0 archive and strong integrity. A one-time main-only job downloads the exact successful run's artifact, verifies all seven SHA-256 checksums recorded in nix/reviewed-locks.sha256 and commits those bytes without force. No normal run regenerates locks. Promotion uses scoped contents:write only in its own job, and the promotion run builds the resulting commit but does not deploy under the earlier event SHA. Next normal main run or manual dispatch deploys after verification. Remove the one-time job/checksum file after promotion is confirmed.
Hestia v3.1.0 action and binary version pinned; upstream cache filter enabled, PRs read-only. No external server or account. Nix native filesets isolate catalogue and web inputs; stable catalogue input identity is embedded in expensive builds, while final assembly stamps current Git revision in published JSON/build-info and preserves catalogue_revision. Reference skipped unless relevant paths change, explicit dispatch, initial promotion or unavailable base. Build summary records plan time, wall time and output store path; same-run warm build checks identical store path. Historical pre-cache run elapsed ~21m12s (7m19s lock generation; 5m20s docs; 2m06s reference; 2m25s site; 3m46s browser). First run after change is not a controlled cold-vs-remote-cache test; compare another fresh runner at same revision via dispatch. Cache retention/eviction may cause misses. No extra paid infrastructure. 

## Default toolchain and native checks (2026-12-07)
Use pinned Nixpkgs default Gradle 8.14.8, default JDK 21, Node 24 and Yarn instead of custom Gradle distributions or duplicate shells. CI explicitly records candidate Gradle lock updates when toolchain/build definitions change; candidate builds never deploy until reviewed locks are committed. Lock update maintenance no longer refuses legitimate new Yarn locks. Permanent lock promotion job and temporary checksum manifest removed. Native checks expose catalogue JSON, dependency locks, documentation, web, reference and site through nix flake check; CI runs relevant checks and keeps browser smoke outside the sandbox. Independent catalogue-json output generates public JSON without Kotlin compilation and verifies byte parity with existing generated Compose data before publication. Runtime JSON loading/serialization is a follow-up (would add Kotlin JSON libraries and alter existing catalogue screens); not yet implemented. Separate Yarn-free reference experiment uses Kotlin's kotlin.js.yarn=false and bundled NPM, tests online then offline with existing npm cache, emits actual package-lock.json. This is not yet a fully Nix-sandboxed NPM build; keep proven Yarn production path until native NPM cache packaging and browser validation pass. 

## NPM sandbox experiment
Run 47746364066 passed default Gradle 8.14.8 / Kotlin 2.5.0 native NPM online (1m48s) and offline (57s) distributions, with no Yarn, Webpack or tooling tasks in the production graph. The exact package-lock.json from artifact 16028427587 has one registry archive, @js-joda/core 3.2.0, identical SHA512 integrity to the Yarn lock. Next experiment directly fetches the lock's immutable remote tarballs using native Nix fetchurl, fills an offline NPM cache via npm cache add in a Nix derivation, uses Kotlin's NPM package manager with original package-lock.json and no Yarn in the build inputs, and records separate candidate Gradle dependencies. Sandbox and browser verification are required before switching production. No new package management framework. Local synthetic NPM workspace/tarball test confirmed offline content-addressed cache installation; actual Kotlin Nix sandbox still unverified.
