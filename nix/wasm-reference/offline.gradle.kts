
// AndroidX-inspired offline configuration. Applied only to the reference build.
// https://github.com/androidx/androidx/blob/64c05c19ea5a6575c3336db64e826dd114a865ca/buildSrc/private/src/main/kotlin/androidx/build/AndroidXRootImplPlugin.kt
val cgCapture = System.getenv("CG_CAPTURE_LOCKS")?.let { file(it) }
val cgMirror = System.getenv("CG_OFFLINE_MIRROR")
val cgNpm = tasks.withType<org.jetbrains.kotlin.gradle.targets.js.npm.tasks.KotlinNpmInstallTask>()
cgNpm.configureEach {
    if (name == "kotlinWasmNpmInstall" && cgMirror != null) {
        args.addAll(listOf("--offline", "--frozen-lockfile"))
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
                lock.copyTo(cgCapture.resolve("tooling.yarn.lock"), overwrite = true)
                manifest.copyTo(cgCapture.resolve("tooling.package.json"), overwrite = true)
            }
            if (cgMirror != null) {
                check(lock.readBytes().contentEquals(java.io.File(System.getenv("CG_TOOLING_LOCK")).readBytes())) {
                    "Kotlin tooling lock differs from the reviewed lock"
                }
            }
        }
    }
}
