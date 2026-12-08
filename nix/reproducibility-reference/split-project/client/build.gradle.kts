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
        }
        commonTest.dependencies { implementation(kotlin("test")) }
        jvmMain.dependencies { implementation(libs.sqldelight.sqlite.driver) }
        jvmTest.dependencies { implementation(compose.desktop.currentOs) }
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
        }
    }
}
