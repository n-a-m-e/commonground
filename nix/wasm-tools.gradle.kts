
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
