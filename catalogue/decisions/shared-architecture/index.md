# Reference-led shared application architecture

```{decision} Reference-led shared application architecture
:id: D_SHARED_ARCHITECTURE
:status: Agreed
:tracking: COM-4, COM-1, COM-60
:affects: F_CROSS_PLATFORM, F_SQL_FIRST, C_SQL, C_UI
:reviewed_on: 2026-12-08
:review_state: Reviewed

Use KotlinConf for the full-stack module structure, PeopleInSpace for SQLDelight and shared data management, and the official Kotlin template for platform configuration. These are architectural references, not dependencies or instructions to copy their complete stacks.

**Module boundaries.** Shared platform-independent core, shared Compose client, separate server, thin platform application entry points as needed. Both client and server depend on core; server must not depend on Compose, Skia or client database drivers. Use ordinary Kotlin packages before adding Gradle modules without a demonstrated benefit. Keep feature documentation separate from reusable code; no per-feature branches required.

**Data management.** Prefer typed SQLDelight queries and reactive Kotlin Flow for justified local data, target-specific drivers, shared repository logic and transactional updates. PostgreSQL remains authoritative; local client data is an advisory cache or drafts. Do not copy PeopleInSpace's destructive refresh or treat local state as an authorisation source. Verify browser driver, storage durability, migrations, encryption and synchronisation separately; use the existing SQL-first decision and narrow trusted fallback.

**Platforms.** Use standard Kotlin Multiplatform source sets, thin launchers and shared Compose Material 3. Add targets only with verified toolchain/dependency and functional support. Prefer official navigation, lifecycle, resources and adaptive components when needed, not additional frameworks by default. Default pinned Nixpkgs tools where suitable; one canonical Gradle version catalogue for CommonGround-owned builds and native dependency recording. Preserve independent upstream fixtures.

**References.** [KotlinConf](https://github.com/JetBrains/kotlinconf-app/blob/2e543d696f2916d1de652fd6df1772d370f7c65d/settings.gradle.kts), [PeopleInSpace](https://github.com/joreilly/PeopleInSpace/blob/2db46a039837989b3a9337a56bab832318c05fa4/common/build.gradle.kts), [official Kotlin template](https://github.com/Kotlin/KMP-App-Template/blob/6b6d09e4f3f5e845116422d59b658791ed6149c6/settings.gradle.kts). Source-level observations, not new cross-platform conformance results.

**Scope.** Design direction only. COM-75 documentation-first and COM-67 backend approval remain in force. No application implementation, backend or paid runtime authorised. Keep native Nix sandbox, independent reproducibility, reviewed locks and platform tests under COM-60.
```
