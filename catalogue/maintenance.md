# Maintaining the catalogue

COM-75 governs this documentation-only foundation. YouTrack is authoritative for approved planning decisions; these curated version-controlled records are authoritative for public descriptions. Do not duplicate the public list or export private issue descriptions.

- Add one stable folder and one canonical ID for each distinct feature. Link multiple goals rather than duplicate records. Use shared component references for overlapping implementation.
- Update affected feature records with every substantive change; include the decision status, delivery status, relevant issue IDs, review date and comparison/evidence references.
- Decision status: Proposed, Research, Agreed, Superseded. Delivery status: Planned, In progress, Prototype, Implemented, Tested, Released, Retired. These are independent.
- Seeded means initial inventory, Needs review means outstanding comparison review, Reviewed means checked against authoritative evidence. Dates on seeded records describe initial curation, not an independent substantive review.
- Comparisons must identify the relevant documented functionality, meaningful differences, source and date; use unknown rather than assume absence. The initial references are not a competitive audit.
- Keep private data, secrets, reports and sensitive operational details out of the public catalogue. Review every public record and generated artifact before release.
- Reconcile all current decisions and historic supersessions against the inventory; expand composite records into distinct features where necessary. Check affected dependencies and retire replaced records explicitly.
- Update tests and implementation references as work progresses. No inferred implementation merely from passing a component test.

## Build

From repository root (Python 3.12):

```bash
python catalogue-tools/check_source.py catalogue --source-json build/source-needs.json
python catalogue-tools/validate.py build/source-needs.json
python -m pip install -r catalogue/requirements.txt
python -m sphinx -b html -W --keep-going catalogue build/catalogue
python catalogue-tools/validate.py build/catalogue/needs.json
python catalogue-tools/check_source.py catalogue --export build/catalogue/needs.json
```

CI produces the catalogue artifact and assembles it with the unchanged Artboard export for Pages. A source commit and build date are published by CI. The existing gallery remains the project root; documentation is under /features/.

## Outstanding completion checks

- Review the complete inventory against the current decision register; split/merge overlapping records as needed.
- Review the comparison sources and add meaningful feature-specific comparison findings.
- Validate the built site, keyboard accessibility and mobile layout; determine whether inline expansion is needed beyond detail links.
- Verify links, build and Pages deployment. Pin transitive dependencies after a working resolution.
- Obtain owner approval before continuing application work.
