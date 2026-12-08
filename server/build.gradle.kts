plugins {
    id("org.jetbrains.kotlin.jvm")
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

application {
    mainClass = "commonground.server.MainKt"
    applicationName = "commonground-server"
}
tasks.test { useJUnitPlatform() }
