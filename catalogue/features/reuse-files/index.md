# Reuse files when forwarding

```{feature} Reuse files when forwarding
:id: F_REUSE_FILES
:beneficiary: Both
:status: Agreed
:delivery: Planned
:summary: Avoid unnecessary uploads and encryptions for already authorised content.
:approach: Reuse ciphertext and independently permissioned logical Resources; no implicit access expansion.
:goals: G_STORAGE, G_EFFICIENCY
:uses: C_STORAGE, C_CRYPTO, C_PERMISSION
:compared_with: CMP_PROTON
:tracking: COM-18, COM-34
:reviewed_on: 2026-12-06
:review_state: Seeded

**Purpose.** Avoid unnecessary uploads and encryptions for already authorised content.

**Technical approach.** Reuse ciphertext and independently permissioned logical Resources; no implicit access expansion.

**Comparison.** Related reference records identify possible alternatives; precise equivalence and differences require review. 

**Tracking.** [COM-18](https://lsi.youtrack.cloud/issue/COM-18), [COM-34](https://lsi.youtrack.cloud/issue/COM-34). This public summary is a seed, not a claim that the feature has shipped.
```
