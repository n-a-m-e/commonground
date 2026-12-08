// Backend-only root for isolated hermetic JVM builds. The normal workspace
// uses build.gradle.kts for the existing Compose web application.
plugins {
    alias(libs.plugins.kotlinJvm) apply false
    alias(libs.plugins.kotlinMultiplatform) apply false
}
