# COM-68: Artboard compatibility foundation

Source: [Artboard minimal sample and Pages workflow](https://github.com/crowded-libs/artboard/tree/24f88a17bff2912482911fcdfb0d28a24ecfad09). Upstream licence and notices are under licenses/artboard. Adapted build settings and CI are marked in the relevant files. No Artboard engine, café assets or fonts have been copied into source; the published plugin supplies its runtime.

## Build

The first cloud build uses JDK 17 and Gradle 9.5.0, provisioned by GitHub Actions, Kotlin 2.4.0, Compose 1.11.1, Material 3 1.9.0 and Artboard 0.3.0. These are the upstream sample versions, pending compatibility verification. The build uses the published plugin rather than includeBuild. Only the Wasm browser target is configured initially; the UI lives in commonMain for future native targets. No Gradle wrapper binary is required for this first cloud-only workflow.

Run with the specified Gradle version: `gradle --no-daemon artboardDoctor artboardReport artboardExport`. Output: `build/artboard/export`.

## Acceptance

- Gradle resolves the pinned dependencies and compiles Wasm.
- Artboard discovers the smoke-test previews and exports a static gallery.
- Inspect the generated report and ensure no required previews are rejected.
- The owner has enabled Settings > Pages > Source: GitHub Actions and authorised direct commits to main for mockups. Push to main and check the workflow. Verify project subpath, modern browser support, light/dark mode and interaction.
- The toggle is local preview state only; it demonstrates no real safety functionality.

Project-wide licensing, branding, UX and backend remain undecided. CI and publishing must be verified before marking COM-68 complete. No real data or backend service is needed.
