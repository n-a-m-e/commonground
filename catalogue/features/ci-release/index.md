# Reproducible builds and release checks

```{feature} Reproducible builds and release checks
:id: F_CI_RELEASE
:beneficiary: Both
:status: Agreed
:delivery: In progress
:summary: Block production release unless every shipped component is independently reproducible.
:approach: Pinned Nix builds, independent byte-identical rebuilds, verified release manifests, integrity and readiness gates.
:goals: G_INFRA, G_ARCH
:uses: C_INFRA
:compared_with: CMP_GITHUB
:tracking: COM-61, COM-64, COM-21, COM-58, COM-59, COM-60
:reviewed_on: 2026-12-09
:review_state: Seeded

**Purpose.** Production releases require independently reproducible artifacts across all shipped platforms and infrastructure.

**Technical approach.** Two clean independent builds per target, identical full artifact digests, same-revision receipts, reviewed locks, functional and security checks, and verification of distributed artifacts. Signing is separate from deterministic payload verification. Missing or mismatched evidence blocks production release. The public fictional catalogue remains a development preview. Runtime secrets and randomness are excluded from deterministic artifacts.

**Evidence and limits.** The owner confirmed this mandatory prerequisite on 2026-12-09. Independent backend comparison passed in [run 48189675390](https://github.com/n-a-m-e/commonground/actions/runs/48189675390); web output hashes differed, and full native/closure verification and automated production release enforcement are outstanding. See [release policy](https://github.com/n-a-m-e/commonground/blob/main/docs/reproducible-releases.md).

**Comparison.** Related reference records identify possible alternatives; precise equivalence and differences require review. 

**Tracking.** [COM-61](https://lsi.youtrack.cloud/issue/COM-61), [COM-64](https://lsi.youtrack.cloud/issue/COM-64), [COM-21](https://lsi.youtrack.cloud/issue/COM-21), [COM-58](https://lsi.youtrack.cloud/issue/COM-58), [COM-59](https://lsi.youtrack.cloud/issue/COM-59), [COM-60](https://lsi.youtrack.cloud/issue/COM-60). This public summary is a seed, not a claim that the feature has shipped.
```
