// Experimental browser fixture, not a product persistence implementation.
import org.jetbrains.kotlin.gradle.ExperimentalWasmDsl
import org.jetbrains.kotlin.gradle.dsl.KotlinBrowserBundler

plugins {
    alias(libs.plugins.kotlinMultiplatform)
    alias(libs.plugins.sqldelight)
}

kotlin {
    @OptIn(ExperimentalWasmDsl::class)
    wasmJs {
        outputModuleName = "sqlprobe"
        browser(bundler = KotlinBrowserBundler.NONE)
        binaries.executable()
    }
    sourceSets {
        commonMain.dependencies {
            implementation(libs.sqldelight.runtime)
            implementation(libs.sqldelight.async.extensions)
            implementation(libs.sqldelight.coroutines.extensions)
            implementation(libs.kotlinx.coroutines.core)
        }
        wasmJsMain.dependencies {
            implementation(libs.sqldelight.web.worker.driver)
            implementation(libs.kotlinx.browser)
            // The worker is a classic script asset, not an importable JS module.
            // Nix fetches its exact pinned upstream source separately.
            npm("sql.js", libs.versions.sqlJs.get())
        }
    }
}

sqldelight {
    databases {
        create("ProbeDatabase") {
            packageName.set("commonground.probe.db")
            generateAsync.set(true)
        }
    }
}
