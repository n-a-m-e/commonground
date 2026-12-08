# Official Kotlin Multiplatform application template

```{comparison} Official Kotlin Multiplatform application template
:id: CMP_KMP_TEMPLATE
:source_url: https://github.com/Kotlin/KMP-App-Template/blob/6b6d09e4f3f5e845116422d59b658791ed6149c6/settings.gradle.kts
:reviewed_on: 2026-12-08
:review_state: Reviewed

Inspected the pinned settings and [web build](https://github.com/Kotlin/KMP-App-Template/blob/6b6d09e4f3f5e845116422d59b658791ed6149c6/webApp/build.gradle.kts): shared application module, thin platform-specific launchers, standard target/source-set configuration. Adopt the minimal configuration for verified targets only; do not automatically copy optional JS fallback, DI, image loading, toolchain download plugins or unrelated libraries.
```
