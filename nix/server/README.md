# CommonGround server foundation (COM-63, COM-67)

Use the root flake's `nixosModules.server` and `nixosModules.backend` on a future reviewed VPS host. Keep hardware, disks, stable Matrix identity, runtime secrets and ingress outside the shared modules. No paid infrastructure, public raw Synapse/PostgreSQL endpoints or production deployment is authorised.

## Native verification

On x86_64 Linux with KVM:

- `nix build .#server-integration --no-update-lock-file --option sandbox true`: native PostgreSQL and Synapse baseline.
- `nix build .#backend-integration --no-update-lock-file --option sandbox true`: the same fixture with Ktor, all database, Matrix, recovery and backend assertions.
- `nix build .#backend --no-update-lock-file`: normal JVM package, using the unified Maven lock and runtime closure guard.

The shared fixture exercises database role isolation before and after restart, loopback-only services, fictional accounts, private-room message delivery and persistence, plus internal health/readiness and failure/recovery for the backend. It does not prove encryption, federation denial or CommonGround authorisation. Registration credentials are test-only. Ordinary application database provisioning uses native NixOS ensure options; Synapse requires C-locale/template0 SQL. ACL reconciliation runs before services start.

Keep both VM targets until the combined fixture passes. The old standalone backend fixture is retired in favour of the same native NixOS test definition; historical tests remain available in Git.

Reference: [upstream Synapse test](https://github.com/NixOS/nixpkgs/blob/300bae71132bafa9129482de1f63f66e7dd22543/nixos/tests/matrix/synapse.nix). The unified lock passed run [48223195931](https://github.com/n-a-m-e/commonground/actions/runs/48223195931). See [repository architecture](../../docs/repository-architecture.md) and [release policy](../../docs/reproducible-releases.md).
