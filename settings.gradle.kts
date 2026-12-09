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
val matrixCandidate = providers.gradleProperty("cg.scope").orNull
require(matrixCandidate == null || matrixCandidate == "matrix") { "Unknown candidate scope: $matrixCandidate" }
if (matrixCandidate == "matrix") {
    include(":matrixProbe")
    project(":matrixProbe").projectDir = file("tests/integration/matrix")
} else {
    include(":core", ":shared", ":webApp", ":sqlProbe", ":server")
    project(":sqlProbe").projectDir = file("shared/data")
}
