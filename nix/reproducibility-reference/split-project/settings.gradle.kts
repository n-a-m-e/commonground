rootProject.name = "commonground-split-reference"

pluginManagement {
    repositories {
        gradlePluginPortal()
        mavenCentral()
        google { mavenContent { includeGroupAndSubgroups("androidx") } }
    }
}

dependencyResolutionManagement {
    repositories {
        mavenCentral()
        google { mavenContent { includeGroupAndSubgroups("androidx") } }
    }
}

include("core", "server", "client")
