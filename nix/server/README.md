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
provisioning design. Ordinary application database and user setup now uses native NixOS ensure options. Synapse retains its required first-install C-locale/template0 SQL; setup reconciles database ACLs before application services start. Later migrations and retention must be designed separately. The new provisioning change is pending VM verification.

No Docker, paid VPS, external object storage, backups, Rclone daemon or public ingress is required for this first slice. Ktor is now an additional independent backend target, not required for the baseline VM test. Do not expose
Synapse directly: the future gateway must enforce CommonGround policy on all
supported paths. No production configuration is supplied yet.

Reference: [pinned upstream Synapse test](https://github.com/NixOS/nixpkgs/blob/300bae71132bafa9129482de1f63f66e7dd22543/nixos/tests/matrix/synapse.nix)
and [native module](https://github.com/NixOS/nixpkgs/blob/300bae71132bafa9129482de1f63f66e7dd22543/nixos/modules/services/matrix/synapse.nix).
Use upstream service and test functionality rather than copying its
federation, Redis, email or multi-worker configuration.

## Kotlin backend

Build `nix build .#backend --no-update-lock-file` and run the complete backend service test with `nix build .#backend-integration --no-update-lock-file`. Import `nixosModules.backend` alongside `nixosModules.server` to configure the native internal systemd service. The backend uses the root settings and version catalogue. The normal workspace includes the root Compose project, core and server; native packages select web or backend scopes to avoid unnecessary toolchain dependencies. The client consumes shared core contracts. Both packages use `nix/gradle-package.nix`. Refresh candidate dependency locks using `nix run .#update-locks -- all` (or `web`, `all`). The current backend dependency manifest has passed independent sandbox builds and comparisons. No application endpoints other than health/readiness are exposed.

Evidence: [initial two-VM run](https://github.com/n-a-m-e/commonground/actions/runs/48159426939) completed database separation, registration denial, messaging and persistence assertions; only the upload of the empty output directory failed. The updated CI uploads actual logs and a commit receipt. The separate backend VM exercises service startup, loopback access and readiness failure/recovery when Synapse is stopped. Neither this test nor the direct Matrix fixture is a security gateway or production approval.

Next: investigate a single native Maven manifest and preserve separate runtime closures, establish PostgreSQL SQLDelight dialect and migration tests, then add Trixnity JVM integration with the live VM. The browser/Wasm Trixnity probe is separate and still has an initialization failure. No production deployment or real-user data.

## Simplification evidence (COM-60)

At ba9273a, both locked backend builds and comparison plus server VM checks passed with the shared Gradle root. The obsolete backend script and independent Wasm reference are retired. Current coordinate comparison: 560 web entries, 710 backend entries, 294 identical repository/coordinate/extension keys, zero conflicting hashes, 976 union entries. A single lock is feasible to investigate; actual clean recording and rebuild tests are required before adoption. A union is not by itself evidence of resolution. The unified candidate has subsequently passed and replaced both locks (48219183566); new revision regression tests required.
