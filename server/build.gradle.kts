plugins {
    alias(libs.plugins.kotlinJvm)
    alias(libs.plugins.kotlinMultiplatform) apply false
    application
}

kotlin { jvmToolchain(21) }

dependencies {
    implementation(project(":core"))
    implementation(libs.ktor.core)
    implementation(libs.ktor.netty)
    testImplementation(libs.ktor.test)
    testImplementation(kotlin("test"))
    testImplementation(platform(libs.junit.bom))
    testRuntimeOnly(libs.junit.launcher)
}

application { mainClass = "commonground.server.MainKt" }
tasks.test { useJUnitPlatform() }
