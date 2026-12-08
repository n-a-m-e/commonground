rootProject.name = "commonground-split-reference"

pluginManagement {
    repositories {
        gradlePluginPortal()
        mavenCentral()
        google { mavenContent { includeGroupAndSubgroups("androidx") } }
    }
}

dependencyResolutionManagement {
    versionCatalogs {
        create("libs") {
            // Same checked-in catalogue in the workspace and the isolated Nix build.
            from(files(providers.environmentVariable("CG_VERSION_CATALOG")
                .orElse("../../../gradle/libs.versions.toml").get()))
        }
    }
    repositories {
        mavenCentral()
        google { mavenContent { includeGroupAndSubgroups("androidx") } }
    }
}

include("core", "server", "client")
