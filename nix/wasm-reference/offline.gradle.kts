
// AndroidX-inspired offline configuration. Applied only to the reference build.
// https://github.com/androidx/androidx/blob/64c05c19ea5a6575c3336db64e826dd114a865ca/buildSrc/private/src/main/kotlin/androidx/build/AndroidXRootImplPlugin.kt
val cgCapture = System.getenv("CG_CAPTURE_LOCKS")?.let { file(it) }
val cgMirror = System.getenv("CG_OFFLINE_MIRROR")
// Kotlin 2.5.0 Wasm environment specs expose download and command properties.
// Use Nix-packaged executables rather than Linux binaries downloaded by Gradle.
val cgNode = System.getenv("CG_NODE")
val cgYarn = System.getenv("CG_YARN")
if (cgNode != null && cgYarn != null) {
    plugins.withType<org.jetbrains.kotlin.gradle.targets.wasm.nodejs.WasmNodeJsRootPlugin>().configureEach {
        extensions.configure<org.jetbrains.kotlin.gradle.targets.wasm.nodejs.WasmNodeJsEnvSpec> {
            download.set(false)
            command.set(cgNode)
        }
    }
    plugins.withType<org.jetbrains.kotlin.gradle.targets.wasm.yarn.WasmYarnPlugin>().configureEach {
        extensions.configure<org.jetbrains.kotlin.gradle.targets.wasm.yarn.WasmYarnRootEnvSpec> {
            download.set(false)
            command.set(cgYarn)
            ignoreScripts.set(true)
        }
    }
}
val cgNpm = tasks.withType<org.jetbrains.kotlin.gradle.targets.js.npm.tasks.KotlinNpmInstallTask>()
cgNpm.configureEach {
    if (name == "kotlinWasmNpmInstall") {
        if (cgMirror != null) args.addAll(listOf("--offline", "--frozen-lockfile"))
        if (cgCapture != null) doLast {
            val dir = nodeModules.get().asFile.parentFile
            check(dir.resolve("package.json").isFile && dir.resolve("yarn.lock").isFile) {
                "Missing workspace manifest or lock in " + dir
            }
            cgCapture.resolve("workspace.dir").writeText(dir.absolutePath)
        }
    }
}
tasks.withType<org.jetbrains.kotlin.gradle.targets.js.npm.tasks.KotlinToolingSetupTask>().configureEach {
    if (name == "kotlinWasmToolingSetup") {
        dependsOn(cgNpm)
        if (cgMirror != null) args.addAll(listOf("--offline", "--frozen-lockfile"))
        doLast {
            val lock = destination.file("yarn.lock").get().asFile
            val manifest = destination.file("package.json").get().asFile
            check(lock.isFile && manifest.isFile) { "Missing Kotlin tooling lock or manifest" }
            if (cgCapture != null) {
                cgCapture.resolve("tooling.dir").writeText(destination.get().asFile.absolutePath)
                lock.copyTo(cgCapture.resolve("tooling.yarn.lock"), overwrite = true)
                manifest.copyTo(cgCapture.resolve("tooling.package.json"), overwrite = true)
            }
            if (cgMirror != null) {
                val expected = System.getenv("CG_TOOLING_LOCK")?.takeIf { it.isNotBlank() }?.let { java.io.File(it) }
                check(expected != null && expected.isFile && lock.readBytes().contentEquals(expected.readBytes())) {
                    "Kotlin tooling lock differs from the reviewed lock"
                }
            }
        }
    }
}
