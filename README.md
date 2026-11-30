# CommonGround

Working codename for an experimental community and communication platform.

Initial scope: cloud-hosted visual mockups using Compose Multiplatform and Artboard, with fictional data only. No backend, real authentication or production user data.

Project planning and requirements are maintained in [YouTrack](https://lsi.youtrack.cloud/issues/COM).

Project-wide licensing and final branding are pending governance decisions.

## Initial design previews

This repository contains the organisation, parent and child mockups, shared Material 3 UI, fictional models and interactive Artboard previews. The screens are exploratory; standalone previews have isolated local state. The **Five connected roles** preview shares one fictional scenario across five role panels. No real permissions or messaging are implemented.

See [mockup scope](docs/mockup-scope.md) and [build foundation](docs/artboard-foundation.md).

GitHub Actions builds the gallery on direct commits to main and pull requests. Direct commits to main are authorised for the mockup stage; inspect the build and preview artifact after each change. Repository Settings > Pages > Source must be GitHub Actions (enabled by the owner). The intended gallery URL is https://n-a-m-e.github.io/commonground/ (initial gallery confirmed by project owner; subsequent deployments require verification).

## Connected scenario

Open **Connected demo → Five connected roles** in Artboard. Verify both memberships, request a friendship, approve on both parent screens, send structured messages and revoke. Reset all five views starts over. See [connected scenario](docs/connected-scenario.md). No real backend or cross-device synchronisation.
