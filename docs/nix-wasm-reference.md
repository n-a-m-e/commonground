# Official Kotlin/Wasm Compose build reference

Owner selected the official JetBrains template as a reference build:
https://github.com/Kotlin/kotlin-wasm-compose-template/tree/15114d6b913b0d7f27a34959691eee00951ad7a0

Pinned December 4, 2026 revision, fetched as a non-flake input. The upstream Gradle wrapper specifies 9.8.1 and its SHA-256; use the Nixpkgs Gradle constructor and JDK17 for the experiment. Do not change CommonGround's existing Gradle version.

The template now includes Android, desktop, iOS and web. The minimal web-only adaptation excludes non-web Gradle projects and targets to keep the experiment focused on Kotlin/Wasm and Compose without requiring Android SDK or Xcode. The shared Compose source, web application, upstream version catalog and web distribution task are unchanged. The patch is revision-specific and fails if expected declarations change.

The separate read-only reference workflow records candidate dependencies with Nixpkgs gradle.fetchDeps and attempts :webApp:wasmJsBrowserDistribution in a Nix sandbox. A successful result must contain index.html and a Wasm binary. This is a proof of concept: Node/Yarn/npm offline dependencies and platform-specific tools may require additional declared inputs. An empty deps.json is a bootstrap sentinel, not an approved lock.

Review candidate lockfiles before committing them. Then prove a fresh sandboxed build without regenerating locks. Do not publish the template or replace the existing Pages workflow. Once verified, transfer only the reusable packaging patterns to the CommonGround catalogue. No upstream application source is vendored and no application features are developed.

## Investigation: 2026-12-07 — separate Yarn dependencies from Gradle recording

Evidence: reference Actions archive logs_129020554485.zip, recording at commit 2eb19ab477f09132634cf4f7d7b9cd48841bbbe6. The Node/Yarn TLS proxy hook ran; kotlinWasmNpmInstall, kotlinWasmStoreYarnLock, kotlinWasmToolingSetup, Kotlin production compilation, Binaryen optimization and webpack all succeeded (43 tasks, Gradle BUILD SUCCESSFUL in 2m48s). The subsequent Nix build failed while fetching https://registry.yarnpkg.com/@js-joda%2fcore, a package metadata endpoint (not a versioned tarball): expected sha256-o9vITDxd5vnXBkjcfRL0pFSUbxbMT4VA7slkKvRTrmw=, got sha256-OgEh4ttnxCAT6OL9WCFBkGYBSkr2eb0FjfLGp9g2c6s=. No sandbox compilation occurred. The registry metadata may change or vary with content negotiation; the log alone cannot distinguish these causes. Do not accept a replacement hash for mutable metadata.

Additional references:
- AndroidX: https://github.com/androidx/androidx/blob/androidx-main/buildSrc/private/src/main/kotlin/androidx/build/AndroidXRootImplPlugin.kt — distinct offline Yarn handling for Kotlin/JS, Wasm and Kotlin tooling.
- Multipaz: https://github.com/openwallet-foundation/multipaz/tree/main/kotlin-js-store — version-controlled JS and Wasm Yarn locks.
- Logseq Nix package: https://github.com/NixOS/nixpkgs/blob/master/pkgs/by-name/lo/logseq/package.nix — separate JVM dependency and Yarn offline caches.

Proposed next experiment (reference first): retain gradle.fetchDeps for Maven/Gradle artifacts and immutable tool downloads; capture generated Wasm Yarn lock(s), including separate tooling lock(s) where applicable, outside the disposable Gradle updater working tree. Review the actual generated package manifests and lockfile paths before configuring the offline mirror. Use pinned Nixpkgs fetchYarnDeps/fixup-yarn-lock or equivalent upstream offline cache tooling to materialize versioned, integrity-checked tarballs. Adapt Kotlin's Yarn install and tooling tasks to use the restored locks and offline mirrors, with a frozen lock policy where supported; ensure no registry metadata request occurs during recording/replay once offline caches are supplied. Regenerate Gradle candidate lock without mutable NPM metadata; verify a clean sandbox build with accepted flake, Maven and Yarn locks and no network access. If Kotlin tooling includes git URLs, verify their pinned commits and offline cache support separately. Do not disable TLS, sandbox, or checksum verification. Do not change Pages, dependency versions or application functionality. This is a proposed implementation direction, not a verified build.

## Adopted reference architecture (owner decision, 2026-12-07)

AndroidX is the primary Kotlin/Wasm offline task reference, Pkl the Gradle/Nixpkgs packaging reference, and Logseq the mixed ecosystem packaging reference. The pinned JetBrains template remains the integration test.

The experimental workflow captures the actual workspace and tooling Yarn locks using the pinned template and Gradle, then calculates candidate cache hashes using Nixpkgs prefetch-yarn-deps. The Nix recipe uses fetchYarnDeps for each cache and adapts archive names to the native Yarn Classic mirror, preserving the original lockfiles and integrity fields. Both npm and tooling tasks run offline/frozen; the tooling lock is checked against the candidate. Gradle recording runs with the offline mirror and rejects npm registry entries, then attempts a sandboxed distribution build. Candidate locks are uploaded for review, not committed automatically. The adapter fails on unsupported dependencies or collisions; this is a diagnostic experiment, not yet a verified reproducible build. No production Pages or application dependency changes.

References: https://github.com/NixOS/nixpkgs/blob/300bae71132bafa9129482de1f63f66e7dd22543/pkgs/build-support/node/fetch-yarn-deps/default.nix and https://github.com/yarnpkg/yarn/blob/v1.22.22/src/fetchers/tarball-fetcher.js. Kotlin 2.5.0 YarnBasics prepares tooling with its embedded yarn.lock, so preserve it rather than rewriting it.

## Native Yarn mirror experiment (owner approved)

The latest previous experiment (logs_129040344459.zip) completed both Yarn cache hashes and Gradle offline recording (2m12s), then failed in the sandbox starting Gradle-downloaded Node v24.22.1. A missing conventional ELF interpreter is a hypothesis, not confirmed by the logs.

Adopt Hermeto's two-stage native Yarn mirror pattern (https://github.com/hermetoproject/hermeto/blob/main/hermeto/core/package_managers/javascript/yarn_classic/main.py). The bootstrap uses pinned Nixpkgs Node 24 and Yarn 1.22.22, Kotlin's generated workspace and tooling manifests/locks, frozen prefetch followed by offline reinstall to create native archives. The script compares overlapping archives and tests each install with empty Yarn caches and removed node_modules. Lifecycle scripts remain disabled. No custom naming or Git archive repacking. The old mirror.js remains in the repository but is not used by this experiment.

For this proof of concept, CI stages the native mirror directory only in its temporary Git index, calculates a recursive Nix path hash, and passes the directory through builtins.path with that hash. The Gradle dependency updater and sandbox build use the hash-pinned mirror and the same Nix-managed Node/Yarn. No archives or candidate hashes are automatically committed. Existing reviewed locks/hashes cannot be silently overwritten. Artifact output includes candidate locks and native archives; review before accepting. This proves the integration first; permanent mirror regeneration/distribution through a fixed-output derivation or other hash-pinned input is follow-up work, not yet delivered. The pinned Node major may differ in patch version from Kotlin's default download; log the actual version. Existing Pages and application code remain unchanged.

## Bundler-free experiment (2026-12-07)
Owner approved removal of Webpack and optional Artboard. logs_129057029030.zip confirms Wasm optimisation succeeded and production Webpack failed launching the legacy downloaded Node executable (ENOENT). Reference now uses Kotlin 2.5.0 browser(NONE) in both modules, explicit module name, generated import-map loader, and official preinstalled Node toolchain. Reject Webpack in production task graph. Retain native Yarn mirror for remaining npm dependencies; capture separate tooling lock only if task runs. Experimental mode, not verified. https://kotlinlang.org/docs/whatsnew25.html#support-for-browser-applications-without-webpack

## Replacement of temporary mirror experiment
The successful bundler-free reference used one archive and no tooling cache. Direct immutable fetchurl/linkFarm from Yarn lock is now the production approach; the old mirror adapter and temporary mirror bootstrap are removed. The shared Nix build recipe rejects Kotlin tooling setup, uses Binaryen from pinned Nixpkgs, and both reference and CommonGround are tested through the consolidated Pages workflow. Candidate lock generation and full CI verification pending.
