# Cross-language product enquiries and orders

```{feature} Cross-language product enquiries and orders
:id: F_CROSS_LANGUAGE_COMMERCE
:beneficiary: Both
:status: Proposed
:delivery: Planned
:summary: Enable buyers and overseas manufacturers to discuss products and orders even when they speak different languages.
:approach: Reuse localised structured Events and typed product specifications, quantities, units, currency, quotations and versioned order confirmations.
:goals: G_MARKET, G_COMMS, G_EXPERIENCE, G_ARCH
:uses: C_EVENT, C_PERMISSION, C_UI, C_ACCOUNTING
:compared_with: CMP_MARKET
:depends_on: F_STRUCTURED_MESSAGE_LOCALISATION, F_MARKETPLACE
:tracking: COM-76
:reviewed_on: 2026-12-06
:review_state: Seeded

**Purpose.** Enable buyers and overseas manufacturers to discuss products and orders even when they speak different languages.

**Technical approach.** Reuse localised structured Events and typed product specifications, quantities, units, currency, quotations and versioned order confirmations.

Preserve original product identifiers, specifications and commercial terms. Both parties must understand and explicitly agree to the same order revision; distinguish displayed locale formatting from currency conversion. Do not silently reinterpret delivery, customs, tax, legal or product-safety terms. International trade compliance and unstructured translation remain research.

**Comparison.** eBay is a marketplace research reference; no equivalence of structured cross-language ordering is asserted.

**Tracking.** [COM-76](https://lsi.youtrack.cloud/issue/COM-76). Planned capability; no implementation or assurance is claimed.
```
