# Shared cross-platform application

```{feature} Shared cross-platform application
:id: F_CROSS_PLATFORM
:beneficiary: Both
:status: Agreed
:delivery: Planned
:summary: Use a consistent app on mobile, desktop and web.
:approach: Compose Multiplatform and adaptive Material 3 UI; shared core and client with thin standard platform entry points; platform integration and accessibility need testing.
:goals: G_EXPERIENCE, G_ARCH
:uses: C_UI
:compared_with: CMP_KOTLIN, CMP_KOTLINCONF, CMP_KMP_TEMPLATE
:tracking: COM-1, COM-49, COM-25
:reviewed_on: 2026-12-08
:review_state: Seeded

**Purpose.** Use a consistent app on mobile, desktop and web.

**Technical approach.** Compose Multiplatform and adaptive Material 3 UI; shared core and client with thin standard platform entry points; platform integration and accessibility need testing.

**Comparison.** See the reference-led shared architecture decision (D_SHARED_ARCHITECTURE) and linked source comparisons. The chosen patterns are planned, not verified CommonGround implementations; precise feature equivalence remains unverified. 

**Tracking.** [COM-1](https://lsi.youtrack.cloud/issue/COM-1), [COM-49](https://lsi.youtrack.cloud/issue/COM-49), [COM-25](https://lsi.youtrack.cloud/issue/COM-25). This public summary is a seed, not a claim that the feature has shipped.
```
