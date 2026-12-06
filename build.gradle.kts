// Adapted from crowded-libs/artboard, commit 24f88a17bff2912482911fcdfb0d28a24ecfad09 (Apache-2.0); see licenses/artboard/LICENSE.
// Changed: published plugin version, CommonGround group, generated public catalogue.
import org.jetbrains.kotlin.gradle.ExperimentalWasmDsl
import org.jetbrains.kotlin.gradle.tasks.KotlinCompilationTask

plugins {
    alias(libs.plugins.kotlinMultiplatform)
    alias(libs.plugins.composeMultiplatform)
    alias(libs.plugins.composeCompiler)
    id("io.github.crowded-libs.artboard") version "0.3.0"
}

group = "org.commonground"

val generatedCatalogueDir = layout.buildDirectory.dir("generated/catalogue/kotlin")
val catalogueJson = layout.buildDirectory.file("generated/catalogue/catalogue.json")
val generateCatalogue by tasks.registering(Exec::class) {
    group = "documentation"
    description = "Validate public feature records and generate Compose data and JSON"
    inputs.dir("catalogue")
    inputs.dir("catalogue-tools")
    inputs.property("sourceRevision", providers.environmentVariable("GITHUB_SHA").orElse("local build"))
    outputs.dir(generatedCatalogueDir)
    outputs.file(catalogueJson)
    commandLine(
        providers.environmentVariable("PYTHON").orElse("python3").get(),
        "catalogue-tools/build_snapshot.py",
        catalogueJson.get().asFile.absolutePath,
        generatedCatalogueDir.get().file("commonground/catalogue/GeneratedCatalogue.kt").asFile.absolutePath,
    )
}

kotlin {
    @OptIn(ExperimentalWasmDsl::class)
    wasmJs {
        browser()
    }

    sourceSets {
        commonMain {
            kotlin.srcDir(generatedCatalogueDir)
            dependencies {
                implementation(libs.compose.runtime)
                implementation(libs.compose.foundation)
                implementation(libs.compose.material3)
                implementation(libs.compose.ui)
                implementation(libs.compose.ui.tooling.preview)
            }
        }
    }
}

tasks.withType<KotlinCompilationTask<*>>().configureEach {
    dependsOn(generateCatalogue)
}
