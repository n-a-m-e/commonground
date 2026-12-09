# Development tools

Build utilities, dependency maintenance and release tooling belong here. Nix package and service definitions remain under nix/. Use the pinned toolchain and preserve reviewed dependency locks. See [repository architecture](../docs/repository-architecture.md).

`build/` contains the Wasm Gradle hook, import-map canonicalisation and its tests, SQL worker preparation and attribution, and CI build timing. Nix definitions reference these tools directly.
