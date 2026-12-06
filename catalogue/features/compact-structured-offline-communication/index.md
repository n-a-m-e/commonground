# Compact structured offline communication

```{feature} Compact structured offline communication
:id: F_COMPACT_STRUCTURED_OFFLINE_COMMUNICATION
:beneficiary: Both
:status: Agreed
:delivery: Planned
:summary: Send compact, encrypted structured messages during internet outages through cooperating nearby devices, with best-effort eventual delivery.
:approach: Use versioned binary semantic encoding, server-assisted undelivered-message synchronisation and opportunistic Bluetooth or local Wi-Fi exchange of missing envelopes, with authenticated delivery acknowledgements and age-based expiration.
:goals: G_COMMS, G_EXPERIENCE, G_ARCH, G_PRIVACY, G_SAFETY
:uses: C_EVENT, C_PERMISSION, C_UI
:compared_with: CMP_MATRIX
:depends_on: F_STRUCTURED_MESSAGE_LOCALISATION
:tracking: COM-77, COM-74, COM-76, COM-34
:reviewed_on: 2026-12-06
:review_state: Seeded

**Purpose.** Allow people to communicate when internet access is unavailable, without needing an uninterrupted route between sender and recipient.

**Agreed requirements.**

- Only predefined structured messages are eligible for mesh forwarding; no unrestricted text or attachments.
- Use compact, versioned binary encoding of semantic identifiers and typed parameters.
- All message contents remain end-to-end encrypted and authenticated.
- Participating devices synchronise eligible undelivered messages with the server when connected.
- Nearby offline devices exchange missing encrypted envelopes over Bluetooth or local Wi-Fi.
- Authenticated recipient acknowledgements stop further distribution.
- Older undelivered messages progressively lose forwarding priority and eventually expire.

**Technical boundaries.** Couriers cannot read messages or acquire relationship authority. Deduplicate opaque identifiers, retain bounded delivery and expiry markers, enforce resource allowances, minimise metadata and preserve safeguarding, blocking and revocation. Delivery is best-effort; offline transport must not bypass required authorisation. Exact binary protocol, cryptographic envelope, eligible queue scope, priority schedule, retention duration, background mobile networking feasibility and Matrix integration remain research.

**Comparison.** Matrix is the existing internet transport reference; offline mesh support is not asserted. Relevant delay-tolerant networking and store-carry-forward implementations remain comparison candidates.

**Tracking.** [COM-77](https://lsi.youtrack.cloud/issue/COM-77), [COM-74](https://lsi.youtrack.cloud/issue/COM-74), [COM-76](https://lsi.youtrack.cloud/issue/COM-76). Planned architecture, not implemented or verified.
```
