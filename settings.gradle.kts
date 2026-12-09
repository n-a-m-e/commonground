// Adapted from crowded-libs/artboard, commit 24f88a17bff2912482911fcdfb0d28a24ecfad09 (Apache-2.0); see licenses/artboard/LICENSE.
pluginManagement {
    repositories {
        google {
            mavenContent {
                includeGroupAndSubgroups("androidx")
                includeGroupAndSubgroups("com.android")
                includeGroupAndSubgroups("com.google")
            }
        }
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositories {
        google {
            mavenContent {
                includeGroupAndSubgroups("androidx")
                includeGroupAndSubgroups("com.android")
                includeGroupAndSubgroups("com.google")
            }
        }
        mavenCentral()
    }
}
rootProject.name = "commonground"
include(":core", ":shared", ":webApp", ":sqlProbe", ":server", ":matrixProbe", ":serverData")
project(":serverData").projectDir = file("server/data")
project(":sqlProbe").projectDir = file("shared/data")
project(":matrixProbe").projectDir = file("tests/integration/matrix")
