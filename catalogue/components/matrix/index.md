# Communication transport

```{component} Communication transport
:id: C_MATRIX
:status: Agreed
:delivery: Planned
:reviewed_on: 2026-12-06
:review_state: Seeded

Internal Matrix communication (Synapse and Trixnity candidates). Matrix carries text and structured references to external encrypted files, never file bytes or Matrix media uploads. Trixnity owns its local Matrix state and encryption repositories; SQLDelight is for CommonGround-specific data. Client-side encryption and recipient key delivery are required; external downloads must comply with network privacy policy. No implementation or production readiness claimed.
```
