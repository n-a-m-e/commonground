# CommonGround server foundation (COM-63, COM-67)

The shared service module is exported as `nixosModules.server` from the existing
root flake. The native NixOS VM test imports exactly this module; a future VPS
host imports it with its own hardware, filesystem, fixed Matrix identity,
state version, runtime secrets and reviewed ingress configuration.

Run `nix build .#server-integration --no-update-lock-file --option sandbox true --print-build-logs`
on an x86_64 Linux builder with KVM. GitHub Actions uses the same command.
The explicit VM target is intentionally separate from the static Pages checks.

The first test covers native PostgreSQL, isolated application and Matrix database
roles, loopback-only Synapse, disabled public registration, fixture account
provisioning, private-room messaging and history after service restart. This is
not a complete test of federation denial, Matrix encryption, moderation or
CommonGround authorisation. Test users and registration secret are fictional and
confined to the test definition. Production registration needs a separate secure
provisioning design. The database initialisation runs only on fresh clusters;
later migrations and retention must be designed separately.

No Docker, paid VPS, external object storage, backups, Rclone daemon or public ingress is required for this first slice. Ktor is now an additional independent backend target, not required for the baseline VM test. Do not expose
Synapse directly: the future gateway must enforce CommonGround policy on all
supported paths. No production configuration is supplied yet.

Reference: [pinned upstream Synapse test](https://github.com/NixOS/nixpkgs/blob/300bae71132bafa9129482de1f63f66e7dd22543/nixos/tests/matrix/synapse.nix)
and [native module](https://github.com/NixOS/nixpkgs/blob/300bae71132bafa9129482de1f63f66e7dd22543/nixos/modules/services/matrix/synapse.nix).
Use upstream service and test functionality rather than copying its
federation, Redis, email or multi-worker configuration.

## Kotlin backend

Build `nix build .#backend --no-update-lock-file` and run the complete backend service test with `nix build .#backend-integration --no-update-lock-file`. Import `nixosModules.backend` alongside `nixosModules.server` to configure the native internal systemd service. The backend uses the root settings and version catalogue. The normal workspace includes the root Compose project, core and server; native packages select web or backend scopes to avoid unnecessary toolchain dependencies. The client does not yet consume core. Both packages use `nix/gradle-package.nix`. Refresh candidate dependency locks using `nix run .#update-locks -- backend` (or `web`, `reference`, `all`). The dependency manifest is a candidate copied from the independently rebuilt COM-60 split reference; the adapted backend must pass its own sandbox build before it is accepted. No application endpoints other than health/readiness are exposed.

Evidence: [initial two-VM run](https://github.com/n-a-m-e/commonground/actions/runs/48159426939) completed database separation, registration denial, messaging and persistence assertions; only the upload of the empty output directory failed. The updated CI uploads actual logs and a commit receipt. The separate backend VM exercises service startup, loopback access and readiness failure/recovery when Synapse is stopped. Neither this test nor the direct Matrix fixture is a security gateway or production approval.

Next: verify the backend build, narrow the dependency manifest through reviewed native lock recording, establish PostgreSQL SQLDelight dialect and migration tests, then add Trixnity JVM integration with the live VM. The browser/Wasm Trixnity probe is separate and still has an initialization failure. No production deployment or real-user data.

## Simplification evidence (COM-60)

The existing web manifest records 383 repository/artifact/file entries; the inherited backend candidate records 696. There are 159 identical shared entries, zero conflicting hashes at identical keys, and 920 entries in their union. Keep separate manifests until the actual backend lock is recorded and independently verified; the candidate includes experimental client dependencies. A shared manifest would also couple cache invalidation. Retain reference tests and experimental branches until real application tests replace their evidence. CI uses one matrix job definition for the separate infrastructure and backend VM targets. The default development shell inherits package inputs. Pages build and deployment passed at e08dab2 (run 48167174915); backend VM verification was still in progress at the observation.
