
// Shared, production-only Kotlin/Wasm configuration. Nix owns the toolchain.
val cgYarn = System.getenv("CG_YARN")
val cgBinaryen = System.getenv("CG_BINARYEN")
if (cgYarn != null) {
    plugins.withType<org.jetbrains.kotlin.gradle.targets.wasm.yarn.WasmYarnPlugin>().configureEach {
        extensions.configure<org.jetbrains.kotlin.gradle.targets.wasm.yarn.WasmYarnRootEnvSpec> {
            download.set(false)
            command.set(cgYarn)
            ignoreScripts.set(true)
        }
    }
}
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
if (System.getenv("CG_OFFLINE_MIRROR") != null) {
    tasks.withType<org.jetbrains.kotlin.gradle.targets.js.npm.tasks.KotlinNpmInstallTask>().configureEach {
        args.addAll(listOf("--offline", "--frozen-lockfile"))
    }
    // Fail rather than accidentally reintroducing the separate Webpack/Karma toolchain.
    allprojects {
        tasks.withType<org.jetbrains.kotlin.gradle.targets.js.npm.tasks.KotlinToolingSetupTask>().configureEach {
            doFirst { error("Unexpected Kotlin tooling setup in native production build") }
        }
    }
}
