plugins {
    alias(libs.plugins.kotlinMultiplatform)
    `maven-publish`
}

group = "example"
version = "1.0.0"

kotlin {
    jvmToolchain(21)
    jvm()
    sourceSets {
        commonTest.dependencies { implementation(kotlin("test")) }
        jvmMain.dependencies { api(libs.coroutines) }
    }
}

tasks.named<Test>("jvmTest") { useJUnitPlatform() }
dependencies {
    "jvmTestRuntimeOnly"(platform(libs.junit.bom))
    "jvmTestRuntimeOnly"(libs.junit.launcher)
}
