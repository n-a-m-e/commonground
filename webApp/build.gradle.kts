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
    wasmJs {
        outputModuleName = "commonground"
        if (providers.gradleProperty("cg.webpack").orNull == "true") {
            browser { commonWebpackConfig { outputFileName = "commonground.js" } }
        } else {
            browser(bundler = KotlinBrowserBundler.NONE)
        }
        binaries.executable()
    }
    sourceSets.wasmJsMain.dependencies {
        implementation(project(":shared"))
        implementation(project(":core"))
        implementation(libs.compose.runtime)
        implementation(libs.compose.ui)
        implementation(libs.kotlinx.serialization.json)
        implementation(libs.kotlinx.coroutines.core)
    }
}
