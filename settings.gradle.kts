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
val scope = providers.gradleProperty("cg.scope").orElse("all").get()
require(scope in setOf("all", "web", "backend", "matrix")) { "Unknown cg.scope: $scope" }
if (scope == "matrix") {
    include(":matrixProbe")
    project(":matrixProbe").projectDir = file("tests/integration/matrix")
} else {
    include(":core")
    if (scope != "backend") {
        include(":shared", ":webApp", ":sqlProbe")
        // Preserve Kotlin/Wasm npm workspace identity until a reviewed lock refresh.
        project(":sqlProbe").projectDir = file("shared/data")
    }
    if (scope != "web") include(":server")
    if (scope == "backend") rootProject.buildFileName = "backend.gradle.kts"
}
