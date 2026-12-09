// Shared client-local data; the executable is a test-only browser harness.
import org.jetbrains.kotlin.gradle.ExperimentalWasmDsl
import org.jetbrains.kotlin.gradle.dsl.KotlinBrowserBundler

plugins {
    alias(libs.plugins.kotlinMultiplatform)
    alias(libs.plugins.sqldelight)
}

kotlin {
    jvmToolchain(21)
    jvm()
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
            implementation(libs.kotlinx.coroutines.core)
        }
        jvmTest.dependencies {
            implementation(kotlin("test"))
            implementation(libs.sqldelight.sqlite.driver)
        }
        wasmJsMain.dependencies {
            implementation(libs.sqldelight.coroutines.extensions)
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

tasks.named<Test>("jvmTest") { useJUnitPlatform() }
dependencies {
    "jvmTestRuntimeOnly"(platform(libs.junit.bom))
    "jvmTestRuntimeOnly"(libs.junit.launcher)
}
