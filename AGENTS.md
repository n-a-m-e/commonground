# CommonGround development instructions

- YouTrack COM is the source of truth for requirements and decisions. Reference COM issue IDs in branch names, commits and pull requests.
- The authorised scope is the initial cloud-only mockup foundation. Do not implement a backend, actual authentication, messaging, payments or real user accounts without separate approval (COM-67).
- Keep Compose UI reusable in commonMain. Prefer state inputs and event callbacks, and keep fictional preview data separate. Add standard Compose @Preview functions for Artboard; name screen functions *ScreenPreview and group by role.
- Use GitHub Actions to compile and export Artboard. Do not assume a local Android SDK or Xcode is available. No additional paid infrastructure or design tools without approval.
- All preview data must be fictional. Never commit secrets, personal information, private research or real child data. Simulated permission states are not security enforcement.
- During the cloud-only mockup stage, direct commits to main are authorised by the project owner. Use small, traceable commits with COM IDs; verify builds and fix or revert failures. Restore a review-based workflow before backend implementation or broader contributor access. Keep applicable third-party licence and attribution notices.
- Run artboardDoctor, artboardReport and artboardExport before claiming a build is verified. Check gallery interaction and accessibility separately.
