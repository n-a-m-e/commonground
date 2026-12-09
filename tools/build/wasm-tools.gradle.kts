
// Shared, production-only Kotlin/Wasm configuration. Nix owns the toolchain.
val cgNode = System.getenv("CG_NODE")
// Kotlin 2.5's npm resolver still uses the legacy NodeJsEnvSpec, even
// when the newer Node.js toolchain mode is configured as preinstalled.
// Configure the root AND subprojects as the Wasm plugin is applied.
if (cgNode != null) {
    allprojects {
        plugins.withType<org.jetbrains.kotlin.gradle.targets.wasm.nodejs.WasmNodeJsPlugin>().configureEach {
            extensions.configure<org.jetbrains.kotlin.gradle.targets.wasm.nodejs.WasmNodeJsEnvSpec> {
                download.set(false)
                command.set(cgNode)
            }
        }
        tasks.withType<org.jetbrains.kotlin.gradle.targets.js.nodejs.NodeJsSetupTask>().configureEach {
            doFirst { error("Unexpected Node download in Nix-managed build") }
        }
    }
}
val cgBinaryen = System.getenv("CG_BINARYEN")
if (cgBinaryen != null) {
    allprojects {
        plugins.withType<org.jetbrains.kotlin.gradle.targets.wasm.binaryen.BinaryenPlugin>().configureEach {
            extensions.configure<org.jetbrains.kotlin.gradle.targets.wasm.binaryen.BinaryenEnvSpec> {
                download.set(false)
                command.set(cgBinaryen)
            }
        }
    }
}
val cgOfflineNpm = System.getenv("CG_OFFLINE_NPM") != null
if (cgOfflineNpm) {
    // Fail rather than accidentally reintroducing the separate Webpack/Karma toolchain.
    allprojects {
        tasks.withType<org.jetbrains.kotlin.gradle.targets.js.npm.tasks.KotlinToolingSetupTask>().configureEach {
            if (System.getenv("CG_MATRIX_WEBPACK") == null) {
                doFirst { error("Unexpected Kotlin tooling setup in native production build") }
            } else {
                doLast {
                    val expected = file(checkNotNull(System.getenv("CG_TOOLING_LOCK")))
                    check(destination.file("package-lock.json").get().asFile.readBytes().contentEquals(expected.readBytes())) {
                        "Kotlin tooling dependency lock changed during offline replay"
                    }
                }
            }
        }
    }
}

// During the isolated standard-browser candidate, capture the lock actually
// produced by Kotlin's native tooling task (the upstream plugin supplies it).
System.getenv("CG_TOOLING_RECORD")?.let { record ->
    allprojects {
        tasks.withType<org.jetbrains.kotlin.gradle.targets.js.npm.tasks.KotlinToolingSetupTask>().configureEach {
            doLast {
                destination.file("package-lock.json").get().asFile.copyTo(file(record), overwrite = true)
            }
        }
    }
}

// Diagnostic hashes from the actual Kotlin linker and Binaryen tasks.
// Preserve raw bytes; never normalise or remove sections to force equality.
allprojects {
    tasks.configureEach {
        if (name == "compileProductionExecutableKotlinWasmJs" ||
            name == "compileProductionExecutableKotlinWasmJsOptimize") {
            doLast {
                val digest = java.security.MessageDigest.getInstance("SHA-256")
                val files = outputs.files.files.flatMap { output ->
                    if (output.isDirectory) output.walkTopDown().filter { it.isFile }.toList()
                    else listOf(output).filter { it.isFile }
                }.distinct().filter { it.extension in setOf("wasm", "mjs", "js", "map") }
                    .sortedBy { it.relativeTo(rootProject.projectDir).invariantSeparatorsPath }
                check(files.any { it.extension == "wasm" }) { "No Wasm output for $path" }
                files.forEach { file ->
                    val hash = digest.digest(file.readBytes()).joinToString("") { "%02x".format(it) }
                    println("CG-WASM-STAGE $path $hash " + file.relativeTo(rootProject.projectDir).invariantSeparatorsPath)
                }
            }
        }
    }
}
