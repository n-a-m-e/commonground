# Automatic localisation of structured communication

```{feature} Automatic localisation of structured communication
:id: F_STRUCTURED_MESSAGE_LOCALISATION
:beneficiary: Both
:status: Agreed
:delivery: Planned
:summary: Communicate across language barriers by viewing structured messages in the language configured on each device.
:approach: Render versioned semantic Definition identifiers and typed parameters using reviewed local language templates; preserve the original meaning, parameters and consent across languages.
:goals: G_COMMS, G_EXPERIENCE, G_COMMUNITY, G_ARCH, G_PRIVACY
:uses: C_EVENT, C_UI, C_PERMISSION
:compared_with: CMP_MATRIX
:depends_on: F_UNIVERSAL_CONCEPTS, F_UNIVERSAL_OPERATIONS
:tracking: COM-76
:reviewed_on: 2026-12-06
:review_state: Seeded

**Purpose.** Communicate across language barriers by viewing structured messages in the language configured on each device.

**Technical approach.** Render versioned semantic Definition identifiers and typed parameters using reviewed local language templates; preserve the original meaning, parameters and consent across languages.

The device language is the default, with an explicit override and safe fallback. Localise grammar, plural forms, date and number presentation without changing values or agreed terms. Keep user-entered names and free text distinct; label unavailable or machine-translated text. Safety-critical ambiguities require clarification. Historical messages may be rendered in another language without changing their semantic identity. Prefer local rendering to disclosure to external translation services.

**Comparison.** Matrix is a potential transport reference; this record does not establish equivalent semantic localisation support.

**Tracking.** [COM-76](https://lsi.youtrack.cloud/issue/COM-76). Planned capability; no implementation or assurance is claimed.
```
