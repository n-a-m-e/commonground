# Database-centric engineering

```{feature} Database-centric engineering
:id: F_SQL_FIRST
:beneficiary: Operator
:status: Agreed
:delivery: Planned
:summary: Keep the backend simple and transactional.
:approach: PostgreSQL authoritative; SQLDelight preferred; trusted narrow fallback; no duplicate rule engine.
:goals: G_ARCH, G_INFRA
:uses: C_SQL
:compared_with: CMP_KOTLIN
:tracking: COM-4, COM-39, COM-28
:reviewed_on: 2026-12-06
:review_state: Seeded

**Purpose.** Keep the backend simple and transactional.

**Technical approach.** PostgreSQL authoritative; SQLDelight preferred; trusted narrow fallback; no duplicate rule engine.

**Comparison.** Related reference records identify possible alternatives; precise equivalence and differences require review. 

**Tracking.** [COM-4](https://lsi.youtrack.cloud/issue/COM-4), [COM-39](https://lsi.youtrack.cloud/issue/COM-39), [COM-28](https://lsi.youtrack.cloud/issue/COM-28). This public summary is a seed, not a claim that the feature has shipped.
```
