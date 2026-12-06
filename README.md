# CommonGround

Working codename for an experimental community and communication platform.

## Current priority: documentation first (COM-75)

The current authorised development scope is the structured public catalogue, not new application or mockup functionality. See the [feature catalogue source](catalogue/index.md) and [maintenance instructions](catalogue/maintenance.md).

- Intended catalogue: https://n-a-m-e.github.io/commonground/features/ (deployment must be verified).
- Planning and decisions: [YouTrack](https://lsi.youtrack.cloud/issues/COM).
- Public records: one canonical feature with links to multiple goals, shared components, comparisons and evidence. Initial records are seeded, not a complete audited feature inventory.
- Application development resumes only after owner review and approval of COM-75. Backend and paid runtime require separate COM-67 approval.

Project-wide licensing and final branding are pending governance decisions.

## Existing design previews

This repository contains the organisation, parent and child mockups, shared Material 3 UI, fictional models and interactive Artboard previews. The screens are exploratory; standalone previews have isolated local state. The **Five connected roles** preview shares one fictional scenario across five role panels. No real permissions or messaging are implemented.

See [mockup scope](docs/mockup-scope.md) and [build foundation](docs/artboard-foundation.md).

The existing gallery remains at https://n-a-m-e.github.io/commonground/. GitHub Actions validates catalogue and gallery, combines the static outputs and publishes one Pages artifact on main. Small direct documentation commits to main are authorised by the owner. Optional PR builds generate preview artifacts without deployment.

## Connected scenario

Open **Connected demo → Five connected roles** in Artboard. Verify both memberships, request a friendship, approve on both parent screens, send structured messages and revoke. Reset all five views starts over. See [connected scenario](docs/connected-scenario.md). No real backend or cross-device synchronisation.
