// Test-only Matrix SDK compatibility, not application messaging.

plugins {
    alias(libs.plugins.kotlinMultiplatform)
    alias(libs.plugins.kotlinxSerialization)
}

group = "org.commonground"

kotlin {
    jvmToolchain(21)
    jvm()
    sourceSets {
        commonMain.dependencies {
            implementation(libs.trixnity.client)
            implementation(libs.ktor.client.mock)
            implementation(libs.kotlinx.coroutines.core)
        }
        jvmMain {
            kotlin.srcDir("../../../shared/communication/src/jvmMain/kotlin")
            dependencies {
                implementation(libs.tor.ktor)
                implementation(libs.ktor.client.java.fixture)
            }
        }
        commonTest.dependencies { implementation(kotlin("test")) }
    }
}

tasks.named<Test>("jvmTest") { useJUnitPlatform() }
dependencies {
    "jvmTestRuntimeOnly"(platform(libs.junit.bom))
    "jvmTestRuntimeOnly"(libs.junit.launcher)
}

// Candidate-only positive-routing harness; use ordinary Gradle JVM outputs.
// Run explicitly outside the offline Nix compilation sandbox, with no credentials.
tasks.register<Sync>("stageTorRouteProbe") {
    from(tasks.named("jvmJar"))
    from(configurations.named("jvmRuntimeClasspath"))
    into(layout.buildDirectory.dir("tor-route-probe"))
}
