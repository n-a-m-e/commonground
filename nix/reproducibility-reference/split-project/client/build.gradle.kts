plugins {
    alias(libs.plugins.kotlinMultiplatform)
    alias(libs.plugins.composeMultiplatform)
    alias(libs.plugins.composeCompiler)
    alias(libs.plugins.sqldelight)
    `maven-publish`
}

group = "example"
version = "1.0.0"

kotlin {
    jvmToolchain(21)
    jvm()
    sourceSets {
        commonMain.dependencies {
            implementation(project(":core"))
            implementation(libs.compose.runtime)
            implementation(libs.compose.foundation)
            implementation(libs.compose.material3)
            implementation(libs.compose.ui)
            implementation(libs.sqldelight.runtime)
            implementation(libs.sqldelight.async.extensions)
        }
        commonTest.dependencies { implementation(kotlin("test")) }
        jvmMain.dependencies { implementation(libs.sqldelight.sqlite.driver) }
        jvmTest.dependencies {
            implementation(compose.desktop.currentOs)
            implementation(libs.coroutines)
        }
    }
}
tasks.named<Test>("jvmTest") {
    useJUnitPlatform()
    systemProperty("java.awt.headless", "true")
}
dependencies {
    "jvmTestRuntimeOnly"(platform(libs.junit.bom))
    "jvmTestRuntimeOnly"(libs.junit.launcher)
}

sqldelight {
    databases {
        create("ReferenceDatabase") {
            packageName.set("example.client.db")
            generateAsync.set(true)
            schemaOutputDirectory.set(file("src/commonMain/sqldelight/databases"))
            verifyMigrations.set(true)
        }
    }
}

// SQLDelight 2.2.1's verification source filter includes .sq/.sqm, not .db.
// Track the historical snapshots too so incremental local checks cannot go stale.
tasks.withType<app.cash.sqldelight.gradle.VerifyMigrationTask>().configureEach {
    inputs.files(fileTree("src/commonMain/sqldelight/databases") { include("*.db") })
        .withPathSensitivity(PathSensitivity.RELATIVE)
}
