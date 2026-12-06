# Mandatory safety enforcement

```{feature} Mandatory safety enforcement
:id: F_MANDATORY_SAFETY
:beneficiary: Both
:status: Agreed
:delivery: Planned
:summary: Prevent modified clients and APIs from bypassing safety restrictions.
:approach: Enforce restricted operations server-side; fail closed and validate real-child pilots.
:goals: G_SAFETY, G_CONTROL
:uses: C_PERMISSION, C_SAFETY
:compared_with: CMP_FAMILY, CMP_IAM
:tracking: COM-6, COM-17, COM-23
:reviewed_on: 2026-12-06
:review_state: Seeded

**Purpose.** Prevent modified clients and APIs from bypassing safety restrictions.

**Technical approach.** Enforce restricted operations server-side; fail closed and validate real-child pilots.

**Comparison.** Related reference records identify possible alternatives; precise equivalence and differences require review. 

**Tracking.** [COM-6](https://lsi.youtrack.cloud/issue/COM-6), [COM-17](https://lsi.youtrack.cloud/issue/COM-17), [COM-23](https://lsi.youtrack.cloud/issue/COM-23). This public summary is a seed, not a claim that the feature has shipped.
```
