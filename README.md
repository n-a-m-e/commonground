# CommonGround

Experimental community and communication platform. The goal is minimal application-specific glue around maintained upstream libraries.

- [Public feature catalogue](https://n-a-m-e.github.io/commonground/features/) — canonical public goals, features, comparisons and requirements. Seeded records are not a complete audited inventory.
- [Fictional application previews](https://n-a-m-e.github.io/commonground/) — exploratory Compose Material 3 screens and connected-role simulation, not security enforcement or real messaging.
- [Repository architecture](docs/repository-architecture.md) and [current build commands](docs/nix-build-foundation.md).
- [YouTrack](https://lsi.youtrack.cloud/issues/COM) — authoritative decisions and requirements.

The current owner-authorised work includes the catalogue, fictional previews, native NixOS server tests, and integration of upstream libraries. No production deployment, real user data, paid runtime or release is authorised. See [development instructions](AGENTS.md) and [release policy](docs/reproducible-releases.md).

The backend and client share one Gradle workspace and reviewed Maven lock. Native NixOS tests exercise PostgreSQL, Synapse and the internal Ktor service. Matrix/Tor client compatibility is still a candidate; the upstream native engine has successfully routed a credential-free Matrix request through Tor on a prior revision, but browser serializer compatibility and privacy/release verification remain incomplete.

Project-wide licensing and final branding are pending governance decisions.
