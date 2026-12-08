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

No Docker, paid VPS, external object storage, backups, Rclone daemon, Ktor
application or public ingress is required for this first slice. Do not expose
Synapse directly: the future gateway must enforce CommonGround policy on all
supported paths. No production configuration is supplied yet.

Reference: [pinned upstream Synapse test](https://github.com/NixOS/nixpkgs/blob/300bae71132bafa9129482de1f63f66e7dd22543/nixos/tests/matrix/synapse.nix)
and [native module](https://github.com/NixOS/nixpkgs/blob/300bae71132bafa9129482de1f63f66e7dd22543/nixos/modules/services/matrix/synapse.nix).
Use upstream service and test functionality rather than copying its
federation, Redis, email or multi-worker configuration.

Next: verify actual CI run, then add independent Ktor backend packaging from the
reviewed shared-layout baseline, migrations, narrow internal gateway, and
Trixnity integration against the running VM. Keep production deployment,
backup/restore, security review and real-user readiness separate.
