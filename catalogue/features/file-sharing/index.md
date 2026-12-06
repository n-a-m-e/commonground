# Encrypted file sharing

```{feature} Encrypted file sharing
:id: F_FILE_SHARING
:beneficiary: User
:status: Agreed
:delivery: Planned
:summary: Share files without repeatedly storing separate copies in conversations.
:approach: Matrix messages carry CommonGround Resource references; permission and key checks remain independent.
:goals: G_COMMS, G_PRIVACY, G_STORAGE
:uses: C_MATRIX, C_STORAGE, C_CRYPTO
:compared_with: CMP_SIGNAL, CMP_PROTON
:tracking: COM-34, COM-18
:reviewed_on: 2026-12-06
:review_state: Seeded

**Purpose.** Share files without repeatedly storing separate copies in conversations.

**Technical approach.** Matrix messages carry CommonGround Resource references; permission and key checks remain independent.

**Comparison.** Related reference records identify possible alternatives; precise equivalence and differences require review. 

**Tracking.** [COM-34](https://lsi.youtrack.cloud/issue/COM-34), [COM-18](https://lsi.youtrack.cloud/issue/COM-18). This public summary is a seed, not a claim that the feature has shipped.
```
