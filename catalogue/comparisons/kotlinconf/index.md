# KotlinConf full-stack module structure

```{comparison} KotlinConf full-stack module structure
:id: CMP_KOTLINCONF
:source_url: https://github.com/JetBrains/kotlinconf-app/blob/2e543d696f2916d1de652fd6df1772d370f7c65d/settings.gradle.kts
:reviewed_on: 2026-12-08
:review_state: Reviewed

Inspected the pinned Gradle settings: independent core and backend, shared client and platform apps. Use these dependency boundaries, not its entire module list or technology choices. CommonGround retains SQLDelight and PostgreSQL rather than copying KotlinConf's persistence implementation. [Pinned settings](https://github.com/JetBrains/kotlinconf-app/blob/2e543d696f2916d1de652fd6df1772d370f7c65d/settings.gradle.kts). No comparative build or security assessment performed.
```
