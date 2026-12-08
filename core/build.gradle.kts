plugins { alias(libs.plugins.kotlinMultiplatform) }

kotlin {
    jvmToolchain(21)
    jvm()
}
