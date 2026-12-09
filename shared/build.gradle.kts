import org.jetbrains.kotlin.gradle.ExperimentalWasmDsl
import org.jetbrains.kotlin.gradle.dsl.KotlinBrowserBundler

plugins {
    alias(libs.plugins.kotlinMultiplatform)
    alias(libs.plugins.composeMultiplatform)
    alias(libs.plugins.composeCompiler)
}

group = "org.commonground"

kotlin {
    @OptIn(ExperimentalWasmDsl::class)
    wasmJs { browser(bundler = KotlinBrowserBundler.NONE) }
    sourceSets.commonMain.dependencies {
        implementation(project(":core"))
        implementation(project(":sqlProbe"))
        implementation(libs.compose.runtime)
        implementation(libs.kotlinx.coroutines.core)
        implementation(libs.kotlinx.serialization.json)
        implementation(libs.compose.foundation)
        implementation(libs.compose.material3)
        implementation(libs.compose.ui)
        implementation(libs.compose.ui.tooling.preview)
    }
}
