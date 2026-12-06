# Three-layer encryption keys

```{feature} Three-layer encryption keys
:id: F_KEY_HIERARCHY
:beneficiary: Both
:status: Agreed
:delivery: Planned
:summary: Share protected files independently of physical storage.
:approach: Device keys protect Resource scope keys which wrap random physical-file keys.
:goals: G_PRIVACY, G_STORAGE
:uses: C_CRYPTO, C_STORAGE
:compared_with: CMP_APPLE, CMP_PROTON
:tracking: COM-18, COM-39
:reviewed_on: 2026-12-06
:review_state: Seeded

**Purpose.** Share protected files independently of physical storage.

**Technical approach.** Device keys protect Resource scope keys which wrap random physical-file keys.

**Comparison.** Related reference records identify possible alternatives; precise equivalence and differences require review. 

**Tracking.** [COM-18](https://lsi.youtrack.cloud/issue/COM-18), [COM-39](https://lsi.youtrack.cloud/issue/COM-39). This public summary is a seed, not a claim that the feature has shipped.
```
