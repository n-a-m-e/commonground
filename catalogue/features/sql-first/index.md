# Database-centric engineering

```{feature} Database-centric engineering
:id: F_SQL_FIRST
:beneficiary: Operator
:status: Agreed
:delivery: Planned
:summary: Keep the backend simple and transactional.
:approach: PostgreSQL authoritative; SQLDelight preferred; shared reactive client data access with target drivers where justified; trusted narrow fallback; no duplicate rule engine.
:goals: G_ARCH, G_INFRA
:uses: C_SQL
:compared_with: CMP_KOTLIN, CMP_KOTLINCONF, CMP_PEOPLE_IN_SPACE
:tracking: COM-4, COM-39, COM-28
:reviewed_on: 2026-12-08
:review_state: Seeded

**Purpose.** Keep the backend simple and transactional.

**Technical approach.** PostgreSQL authoritative; SQLDelight preferred; shared reactive client data access with target drivers where justified; trusted narrow fallback; no duplicate rule engine.

**Comparison.** See the reference-led shared architecture decision (D_SHARED_ARCHITECTURE) and linked source comparisons. The chosen patterns are planned, not verified CommonGround implementations; precise feature equivalence remains unverified. 

**Tracking.** [COM-4](https://lsi.youtrack.cloud/issue/COM-4), [COM-39](https://lsi.youtrack.cloud/issue/COM-39), [COM-28](https://lsi.youtrack.cloud/issue/COM-28). This public summary is a seed, not a claim that the feature has shipped.
```
