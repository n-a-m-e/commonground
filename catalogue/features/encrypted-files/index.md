# End-to-end encrypted files

```{feature} End-to-end encrypted files
:id: F_ENCRYPTED_FILES
:beneficiary: Both
:status: Agreed
:delivery: Planned
:summary: Keep protected file contents unreadable to the runtime operator.
:approach: Devices encrypt and decrypt; interchangeable external storage holds ciphertext. End-to-end encrypted Matrix text carries references and authorised key material, not media bytes. Operational metadata can remain visible.
:goals: G_PRIVACY, G_OWNERSHIP
:uses: C_CRYPTO, C_STORAGE
:compared_with: CMP_APPLE, CMP_PROTON
:tracking: COM-18, COM-39
:reviewed_on: 2026-12-06
:review_state: Seeded

**Purpose.** Keep protected file contents unreadable to the runtime operator.

**Technical approach.** Devices encrypt and decrypt; interchangeable external storage holds ciphertext. End-to-end encrypted Matrix text carries references and authorised key material, not media bytes. Operational metadata can remain visible.

**Comparison.** Related reference records identify possible alternatives; precise equivalence and differences require review. 

**Tracking.** [COM-18](https://lsi.youtrack.cloud/issue/COM-18), [COM-39](https://lsi.youtrack.cloud/issue/COM-39). This public summary is a seed, not a claim that the feature has shipped.
```
