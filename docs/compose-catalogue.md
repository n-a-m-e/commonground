# Compose catalogue

COM-75: the first functional screen is a read-only public catalogue. It is not a real account, settings persistence, or application backend.

## Single source of truth

Canonical MyST records are checked before generating a public schema-version-1 JSON snapshot and an equivalent generated Kotlin snapshot. The latter avoids an extra runtime parser and network dependency in the initial offline implementation. Generated data is a build artifact, not hand-edited Kotlin. Both outputs have the source revision. Sphinx independently builds HTML and exports needs.json; publication requires source/export parity.

Run `gradle generateCatalogue` (Python 3 required; set PYTHON if necessary), or build the existing Artboard gallery. Generated output is in build/generated/catalogue. The Gradle task is a dependency of Kotlin compilation. For an offline local build the revision is labelled local build.

## Access

In the Artboard gallery, open Catalogue > Platform features or Catalogue > Settings / About. The screen uses the same shared theme and commonMain Compose components intended for future app integration. Public access requires no login. The independently generated Sphinx documentation remains at /features/; the public data snapshot is intended at /features/catalogue.json.

## Current functionality

Search across titles, summaries, approaches and linked record titles; filter by goal, beneficiary, decision and delivery; expand individual or all matching features; inspect related record IDs and comparison source links. Display review state separately from delivery. Comparison candidates are explicitly not evidence of parity.

## Remaining acceptance work

Verify Gradle compilation, Artboard discovery and rendered interaction, mobile/desktop accessibility, correct source revision and public Pages publication. A dedicated standalone public Compose route and future app navigation integration remain outstanding. Substantive inventory reconciliation and evidence-backed feature comparisons remain required before COM-75 completion. No other application work is authorised.
