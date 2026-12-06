# Fingerprint caching

```{feature} Fingerprint caching
:id: F_FINGERPRINT_CACHE
:beneficiary: Both
:status: Agreed
:delivery: Planned
:summary: Avoid repeating file hashing unnecessarily.
:approach: Protected cache per immutable version; recompute if untrusted or content changes.
:goals: G_EFFICIENCY, G_STORAGE
:uses: C_MATCH, C_CRYPTO
:compared_with: CMP_PROTON
:tracking: COM-18, COM-39
:reviewed_on: 2026-12-06
:review_state: Seeded

**Purpose.** Avoid repeating file hashing unnecessarily.

**Technical approach.** Protected cache per immutable version; recompute if untrusted or content changes.

**Comparison.** Related reference records identify possible alternatives; precise equivalence and differences require review. 

**Tracking.** [COM-18](https://lsi.youtrack.cloud/issue/COM-18), [COM-39](https://lsi.youtrack.cloud/issue/COM-39). This public summary is a seed, not a claim that the feature has shipped.
```
