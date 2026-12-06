# CommonGround development instructions

- YouTrack COM is authoritative for requirements and decisions. Reference COM issue IDs in branch names, commits and pull requests.
- **COM-75 documentation first.** Only documentation architecture, catalogue content, validation and publishing work is currently authorised. Pause new mockup/application functionality until the owner reviews and approves completion. COM-67 still gates backend, actual authentication, messaging, payments, real user accounts and paid infrastructure.
- Public documentation lives in catalogue/. Keep one stable canonical record per feature and link multiple goals, shared components and requirements. Use Sphinx-Needs and MyST. Do not duplicate shared descriptions or export confidential YouTrack records. Affected catalogue changes are part of definition of done.
- Distinguish proposed, agreed, implemented, tested and released. Seeded records and comparison references are not independently verified. No unsupported security, compliance or competitor claims. Cite evidence and record review dates.
- Use reviewable COM-linked branches and PRs for catalogue work. Build with Sphinx and run catalogue-tools/validate.py before merging. Preserve the existing Artboard gallery and publish both through one Pages artifact. No application source changes for COM-75.
- Keep Compose UI reusable in commonMain; fictional preview data stays separate. Existing mockups and Artboard tooling are preserved, not expanded during the documentation gate.
- Never commit secrets, personal information, private research or real child data. Simulated permission states are not security enforcement.
- Run artboardDoctor, artboardReport and artboardExport before claiming the gallery build is verified. Check accessibility and interaction separately. Preserve applicable third-party licence and attribution notices.
