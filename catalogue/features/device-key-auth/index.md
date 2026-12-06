# Authenticated device keys

```{feature} Authenticated device keys
:id: F_DEVICE_KEY_AUTH
:beneficiary: Both
:status: Agreed
:delivery: Planned
:summary: Prevent silent substitution of keys by an untrusted server.
:approach: Authenticate device/public-key history before key release; protocol remains open.
:goals: G_PRIVACY, G_TRUST
:uses: C_CRYPTO, C_AUTH
:compared_with: CMP_SIGNAL
:tracking: COM-18, COM-39
:reviewed_on: 2026-12-06
:review_state: Seeded

**Purpose.** Prevent silent substitution of keys by an untrusted server.

**Technical approach.** Authenticate device/public-key history before key release; protocol remains open.

**Comparison.** Related reference records identify possible alternatives; precise equivalence and differences require review. 

**Tracking.** [COM-18](https://lsi.youtrack.cloud/issue/COM-18), [COM-39](https://lsi.youtrack.cloud/issue/COM-39). This public summary is a seed, not a claim that the feature has shipped.
```
