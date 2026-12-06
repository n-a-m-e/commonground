# Progressive storage and backups

```{feature} Progressive storage and backups
:id: F_STORAGE_TIERS
:beneficiary: Both
:status: Agreed
:delivery: Planned
:summary: Start with local storage and add external capacity and appropriate recovery when needed.
:approach: Rclone, provider-independent locators and stage-appropriate backups; production restore testing needed.
:goals: G_INFRA, G_STORAGE
:uses: C_INFRA, C_STORAGE
:compared_with: CMP_RCLONE, CMP_NIX
:tracking: COM-18, COM-39
:reviewed_on: 2026-12-06
:review_state: Seeded

**Purpose.** Start with local storage and add external capacity and appropriate recovery when needed.

**Technical approach.** Rclone, provider-independent locators and stage-appropriate backups; production restore testing needed.

**Comparison.** Related reference records identify possible alternatives; precise equivalence and differences require review. 

**Tracking.** [COM-18](https://lsi.youtrack.cloud/issue/COM-18), [COM-39](https://lsi.youtrack.cloud/issue/COM-39). This public summary is a seed, not a claim that the feature has shipped.
```
