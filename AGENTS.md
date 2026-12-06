# CommonGround development instructions

- YouTrack COM is the source of truth for requirements and decisions. Reference COM issue IDs in branch names, commits and pull requests.
- COM-75 is the exclusive current development priority: documentation architecture, catalogue content, validation and static publication only. Pause new application and mockup functionality until the owner reviews and approves completion. COM-67 still gates the real backend and paid runtime.
- Keep Compose UI reusable in commonMain. Prefer state inputs and event callbacks, and keep fictional preview data separate. Add standard Compose @Preview functions for Artboard; name screen functions *ScreenPreview and group by role.
- Use GitHub Actions to compile and export Artboard. Do not assume a local Android SDK or Xcode is available. No additional paid infrastructure or design tools without approval.
- All preview data must be fictional. Never commit secrets, personal information, private research or real child data. Simulated permission states are not security enforcement.
- The owner explicitly authorises small direct commits to main for COM-75 documentation-only development. No pull request is required for these changes. Keep commits scoped and traceable with COM IDs; check builds and fix or revert failures. Do not bypass repository protections. Restore a review-based workflow before backend implementation or broader contributor access. Preserve the existing Artboard gallery and third-party attribution notices.
- Run artboardDoctor, artboardReport and artboardExport before claiming a build is verified. Check gallery interaction and accessibility separately.
