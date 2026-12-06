# Length-preserving encrypted payload

```{feature} Length-preserving encrypted payload
:id: F_LENGTH_PRESERVING_PAYLOAD
:beneficiary: Both
:status: Proposed
:delivery: Planned
:summary: Explore inexpensive size filtering of encrypted files.
:approach: Detached AEAD metadata has overhead and exact optimised size leaks; trade-off unresolved.
:goals: G_STORAGE, G_PRIVACY
:uses: C_CRYPTO, C_MATCH
:compared_with: CMP_PROTON
:tracking: COM-18
:reviewed_on: 2026-12-06
:review_state: Seeded

**Purpose.** Explore inexpensive size filtering of encrypted files.

**Technical approach.** Detached AEAD metadata has overhead and exact optimised size leaks; trade-off unresolved.

**Comparison.** Related reference records identify possible alternatives; precise equivalence and differences require review. 

**Tracking.** [COM-18](https://lsi.youtrack.cloud/issue/COM-18). This public summary is a seed, not a claim that the feature has shipped.
```
