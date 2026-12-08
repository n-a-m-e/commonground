pluginManagement {
    repositories {
        gradlePluginPortal()
        mavenCentral()
    }
}

dependencyResolutionManagement {
    versionCatalogs {
        create("libs") { from(files("../gradle/libs.versions.toml")) }
    }
    repositories { mavenCentral() }
}

rootProject.name = "commonground-server"
include(":core")
project(":core").projectDir = file("../core")
