# Minimum necessary device work

```{feature} Minimum necessary device work
:id: F_DEVICE_TASK_ASSIGNMENT
:beneficiary: Both
:status: Agreed
:delivery: Planned
:summary: Avoid redundant optional computations across devices.
:approach: Scoped reusable results, idempotency, assignment leases and stale rejection; security independence preserved.
:goals: G_EFFICIENCY, G_STORAGE
:uses: C_MATCH, C_SYNC
:compared_with: CMP_PRIVACYTESTS
:tracking: COM-18, COM-39
:reviewed_on: 2026-12-06
:review_state: Seeded

**Purpose.** Avoid redundant optional computations across devices.

**Technical approach.** Scoped reusable results, idempotency, assignment leases and stale rejection; security independence preserved.

**Comparison.** Related reference records identify possible alternatives; precise equivalence and differences require review. 

**Tracking.** [COM-18](https://lsi.youtrack.cloud/issue/COM-18), [COM-39](https://lsi.youtrack.cloud/issue/COM-39). This public summary is a seed, not a claim that the feature has shipped.
```
