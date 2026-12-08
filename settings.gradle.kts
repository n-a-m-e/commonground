// Adapted from crowded-libs/artboard, commit 24f88a17bff2912482911fcdfb0d28a24ecfad09 (Apache-2.0); see licenses/artboard/LICENSE.
// Changed: use published dependencies rather than upstream composite build.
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

// One logical workspace. Nix builds select only the projects needed by the
// corresponding dependency lock; the default developer workspace includes all.
val scope = providers.gradleProperty("cg.scope").orElse("all").get()
require(scope in setOf("all", "web", "backend")) { "Unknown cg.scope: $scope" }
if (scope == "backend") {
    rootProject.buildFileName = "backend.gradle.kts"
}
if (scope != "web") {
    include(":core", ":server")
}
