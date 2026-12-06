# Official Kotlin/Wasm Compose build reference

Owner selected the official JetBrains template as a reference build:
https://github.com/Kotlin/kotlin-wasm-compose-template/tree/15114d6b913b0d7f27a34959691eee00951ad7a0

Pinned December 4, 2026 revision, fetched as a non-flake input. The upstream Gradle wrapper specifies 9.8.1 and its SHA-256; use the Nixpkgs Gradle constructor and JDK17 for the experiment. Do not change CommonGround's existing Gradle version.

The template now includes Android, desktop, iOS and web. The minimal web-only adaptation excludes non-web Gradle projects and targets to keep the experiment focused on Kotlin/Wasm and Compose without requiring Android SDK or Xcode. The shared Compose source, web application, upstream version catalog and web distribution task are unchanged. The patch is revision-specific and fails if expected declarations change.

The separate read-only reference workflow records candidate dependencies with Nixpkgs gradle.fetchDeps and attempts :webApp:wasmJsBrowserDistribution in a Nix sandbox. A successful result must contain index.html and a Wasm binary. This is a proof of concept: Node/Yarn/npm offline dependencies and platform-specific tools may require additional declared inputs. An empty deps.json is a bootstrap sentinel, not an approved lock.

Review candidate lockfiles before committing them. Then prove a fresh sandboxed build without regenerating locks. Do not publish the template or replace the existing Pages workflow. Once verified, transfer only the reusable packaging patterns to the CommonGround catalogue. No upstream application source is vendored and no application features are developed.
