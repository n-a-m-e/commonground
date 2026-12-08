# Simple initial infrastructure

```{feature} Simple initial infrastructure
:id: F_SINGLE_SERVER
:beneficiary: Operator
:status: Agreed
:delivery: In progress
:summary: Start with inexpensive infrastructure and expand only when justified.
:approach: NixOS, PostgreSQL and native services; Hetzner-first direction; no unnecessary orchestration.
:goals: G_INFRA
:uses: C_INFRA, C_SQL
:compared_with: CMP_NIX
:tracking: COM-39, COM-63
:reviewed_on: 2026-12-09
:review_state: Needs review

**Purpose.** Start with inexpensive infrastructure and expand only when justified.

**Technical approach.** NixOS, PostgreSQL and native services; Hetzner-first direction; no unnecessary orchestration.

**Development evidence.** Shared native NixOS module and disposable VM integration test are under development in `nix/server/` (COM-63). PostgreSQL and Synapse use local storage; no production deployment or external credentials are required. Verification is pending CI; this does not establish application-level authorisation, encryption or production readiness.

**Comparison.** Related reference records identify possible alternatives; precise equivalence and differences require review. 

**Tracking.** [COM-39](https://lsi.youtrack.cloud/issue/COM-39), [COM-63](https://lsi.youtrack.cloud/issue/COM-63). This public summary is a seed, not a claim that the feature has shipped.
```
