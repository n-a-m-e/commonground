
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
val cgOfflineNpm = System.getenv("CG_OFFLINE_NPM") != null
if (System.getenv("CG_OFFLINE_MIRROR") != null || cgOfflineNpm) {
    tasks.withType<org.jetbrains.kotlin.gradle.targets.js.npm.tasks.KotlinNpmInstallTask>().configureEach {
        if (cgOfflineNpm) args.addAll(listOf("--offline", "--ignore-scripts", "--no-audit", "--no-fund"))
        else args.addAll(listOf("--offline", "--frozen-lockfile"))
    }
    // Fail rather than accidentally reintroducing the separate Webpack/Karma toolchain.
    allprojects {
        tasks.withType<org.jetbrains.kotlin.gradle.targets.js.npm.tasks.KotlinToolingSetupTask>().configureEach {
            doFirst { error("Unexpected Kotlin tooling setup in native production build") }
        }
    }
}
