// Test-only Matrix SDK compatibility, not application messaging.
import org.jetbrains.kotlin.gradle.ExperimentalWasmDsl
import org.jetbrains.kotlin.gradle.dsl.KotlinBrowserBundler

plugins {
    alias(libs.plugins.kotlinMultiplatform)
    alias(libs.plugins.kotlinxSerialization)
}

group = "org.commonground"

kotlin {
    jvmToolchain(21)
    jvm()
    @OptIn(ExperimentalWasmDsl::class)
    wasmJs {
        outputModuleName = "matrixprobe"
        browser(bundler = KotlinBrowserBundler.NONE)
        binaries.executable()
    }
    sourceSets {
        commonMain.dependencies {
            implementation(libs.trixnity.client)
            implementation(libs.ktor.client.mock)
            implementation(libs.kotlinx.coroutines.core)
        }
        jvmMain.dependencies {
            implementation(libs.ktor.client.okhttp)
            implementation(libs.tor.ktor)
        }
        wasmJsMain.dependencies { implementation(libs.trixnity.indexeddb) }
        commonTest.dependencies { implementation(kotlin("test")) }
    }
}

tasks.named<Test>("jvmTest") { useJUnitPlatform() }
dependencies {
    "jvmTestRuntimeOnly"(platform(libs.junit.bom))
    "jvmTestRuntimeOnly"(libs.junit.launcher)
}
