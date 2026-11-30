# CommonGround

Working codename for an experimental community and communication platform.

Initial scope: cloud-hosted visual mockups using Compose Multiplatform and Artboard, with fictional data only. No backend, real authentication or production user data.

Project planning and requirements are maintained in [YouTrack](https://lsi.youtrack.cloud/issues/COM).

Project-wide licensing and final branding are pending governance decisions.

## Initial design previews

This repository contains the organisation, parent and child mockups, shared Material 3 UI, fictional models and interactive Artboard previews. The screens are exploratory; each preview has isolated local state. No real permissions or messaging are implemented.

See [mockup scope](docs/mockup-scope.md) and [build foundation](docs/artboard-foundation.md).

GitHub Actions builds the gallery on direct commits to main and pull requests. Direct commits to main are authorised for the mockup stage; inspect the build and preview artifact after each change. Repository Settings > Pages > Source must be GitHub Actions (enabled by the owner). The intended gallery URL is https://n-a-m-e.github.io/commonground/ (not yet verified live).
