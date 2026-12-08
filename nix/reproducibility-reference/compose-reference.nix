# COM-60: cumulative Compose extension of the verified Ktor fixture.
# Synthetic only; not CommonGround product UI. Based on the offscreen testing
# approach in Tono's shared/test@jvm/ShowcaseRenderTest.kt, not its build system.
{ ktor, lib, stdenv, makeFontsConf, dejavu_fonts, fontconfig, freetype, libGL, libx11, libxext, libxi, libxrender, libxtst,
  libxrandr, libxcursor, libxfixes }:
ktor.overrideAttrs (finalAttrs: previousAttrs: {
  pname = "commonground-kotlin-compose-reference";
  FONTCONFIG_FILE = makeFontsConf { fontDirectories = [ dejavu_fonts ]; };
  LD_LIBRARY_PATH = lib.makeLibraryPath [
    stdenv.cc.cc.lib fontconfig freetype libGL
    libx11 libxext libxi libxrender libxtst
    libxrandr libxcursor libxfixes
  ];
  postPatch = (previousAttrs.postPatch or "") + ''
    # Compose's transitive AndroidX dependencies may be published in Google Maven.
    # Restrict the additional repository to relevant groups.
    python3 - <<'PY'
    from pathlib import Path
    p = Path("settings.gradle.kts")
    t = p.read_text()
    anchor = "dependencyResolutionManagement {\n    repositories {"
    assert t.count(anchor) == 1
    p.write_text(t.replace(anchor, anchor + """
            google {
                mavenContent { includeGroupAndSubgroups("androidx") }
            }"""))
    p = Path("shared/build.gradle.kts")
    t = p.read_text()
    anchor = '    id("org.jetbrains.kotlin.multiplatform")'
    assert t.count(anchor) == 1
    p.write_text(t.replace(anchor, anchor + '\n    id("org.jetbrains.compose") version "1.9.0"\n    id("org.jetbrains.kotlin.plugin.compose") version "2.2.20"'))
    PY
    cat >> shared/build.gradle.kts <<'GRADLE'

    kotlin {
        sourceSets {
            commonMain.dependencies {
                implementation(compose.runtime)
                implementation(compose.foundation)
                implementation(compose.material3)
                implementation(compose.ui)
            }
            jvmTest.dependencies {
                implementation(compose.desktop.currentOs)
            }
        }
    }

    tasks.named<Test>("jvmTest") {
        systemProperty("java.awt.headless", "true")
    }
    GRADLE

    # Compose 1.9 moved desktop Runtime upstream to AndroidX. The old
    # JetBrains runtime is a forwarding artifact with the same JAR basename.
    # Keep Gradle's duplicate-file checks enabled; normalize only this
    # runtime dependency in the server's JVM distribution.
    cat >> app/build.gradle.kts <<'GRADLE'

    dependencies {
        runtimeOnly("androidx.compose.runtime:runtime:1.9.0")
    }

    configurations.named("runtimeClasspath") {
        exclude(group = "org.jetbrains.compose.runtime", module = "runtime")
        exclude(group = "org.jetbrains.compose.runtime", module = "runtime-desktop")
    }

    val verifyComposeRuntimePackaging by tasks.registering {
        doLast {
            val artifacts = configurations.getByName("runtimeClasspath")
                .incoming.artifacts.artifacts
            val runtimeJars = artifacts.filter { it.file.name == "runtime-desktop-1.9.0.jar" }
            runtimeJars.forEach { println("Compose runtime artifact: " + it.id.componentIdentifier.displayName) }
            check(runtimeJars.size == 1) { "Expected exactly one Compose runtime JAR: " + runtimeJars }
            val origin = runtimeJars.single().id.componentIdentifier
                as org.gradle.api.artifacts.component.ModuleComponentIdentifier
            check(origin.group == "androidx.compose.runtime" && origin.module == "runtime-desktop" &&
                origin.version == "1.9.0") { "Unexpected Compose runtime origin: " + origin }
        }
    }

    tasks.matching { it.name in listOf("distTar", "distZip", "installDist") }.configureEach {
        dependsOn(verifyComposeRuntimePackaging)
    }
    GRADLE

    mkdir -p shared/src/commonMain/kotlin/example/shared
    cat > shared/src/commonMain/kotlin/example/shared/ReferenceCard.kt <<'KOTLIN'
    package example.shared

    import androidx.compose.foundation.background
    import androidx.compose.foundation.layout.Box
    import androidx.compose.foundation.layout.Column
    import androidx.compose.foundation.layout.fillMaxSize
    import androidx.compose.foundation.layout.fillMaxWidth
    import androidx.compose.foundation.layout.height
    import androidx.compose.foundation.layout.padding
    import androidx.compose.material3.MaterialTheme
    import androidx.compose.material3.Surface
    import androidx.compose.material3.Text
    import androidx.compose.material3.lightColorScheme
    import androidx.compose.runtime.Composable
    import androidx.compose.ui.Modifier
    import androidx.compose.ui.graphics.Color
    import androidx.compose.ui.text.font.FontFamily
    import androidx.compose.ui.unit.dp
    import androidx.compose.ui.unit.sp

    @Composable
    fun ReferenceCard() {
        MaterialTheme(colorScheme = lightColorScheme()) {
            Surface(Modifier.fillMaxSize(), color = Color(0xfffafafa)) {
                Column {
                    Box(Modifier.fillMaxWidth().height(36.dp).background(Color(0xff205080)))
                    Text(
                        exclaim("Hello, Nix"),
                        modifier = Modifier.padding(12.dp),
                        color = Color.Black,
                        fontFamily = FontFamily.SansSerif,
                        fontSize = 18.sp
                    )
                }
            }
        }
    }
    KOTLIN

    mkdir -p shared/src/jvmTest/kotlin/example/shared
    cat > shared/src/jvmTest/kotlin/example/shared/ComposeRenderTest.kt <<'KOTLIN'
    package example.shared

    import androidx.compose.ui.ExperimentalComposeUiApi
    import androidx.compose.ui.ImageComposeScene
    import androidx.compose.ui.unit.Density
    import java.io.ByteArrayInputStream
    import java.io.File
    import javax.imageio.ImageIO
    import kotlin.test.Test
    import kotlin.test.assertEquals
    import kotlin.test.assertNotNull
    import kotlin.test.assertTrue

    @OptIn(ExperimentalComposeUiApi::class)
    class ComposeRenderTest {
        private fun verify(density: Int) {
            val width = 320 * density
            val height = 180 * density
            val scene = ImageComposeScene(width = width, height = height, density = Density(density.toFloat(), 1f)) {
                ReferenceCard()
            }
            try {
                scene.render(0).close()
                val image = scene.render(600_000_000L)
                val bytes = try {
                    assertNotNull(image.encodeToData()).use { it.bytes }
                } finally {
                    image.close()
                }
                val pixels = assertNotNull(ImageIO.read(ByteArrayInputStream(bytes)))
                assertEquals(width, pixels.width)
                assertEquals(height, pixels.height)
                assertEquals(0xff205080.toInt(), pixels.getRGB(5 * density, 5 * density))
                assertEquals(0xfffafafa.toInt(), pixels.getRGB(width - 5, height - 5))
                // Check that text actually produced dark ink below the coloured band.
                val ink = (40 * density until 100 * density).sumOf { y ->
                    (8 * density until 250 * density).count { x ->
                        val c = pixels.getRGB(x, y)
                        ((c shr 16) and 255) < 100 &&
                            ((c shr 8) and 255) < 100 && (c and 255) < 100
                    }
                }
                assertTrue(ink > 40 * density * density, "Expected rendered text")
                File("build/reference-renders").apply { mkdirs() }
                    .resolve("density-$density.png").writeBytes(bytes)
            } finally {
                scene.close()
            }
        }

        @Test fun densityOne() = verify(1)
        @Test fun densityTwo() = verify(2)
    }
    KOTLIN
  '';
  postCheck = (previousAttrs.postCheck or "") + ''
    python3 - <<'PY'
    from pathlib import Path
    import xml.etree.ElementTree as ET
    path = Path("shared/build/test-results/jvmTest/TEST-example.shared.ComposeRenderTest.xml")
    suite = ET.parse(path).getroot()
    assert int(suite.attrib["tests"]) == 2, suite.attrib
    assert all(int(suite.attrib.get(k, "0")) == 0 for k in ("failures", "errors", "skipped")), suite.attrib
    for density in (1, 2):
        p = Path("shared/build/reference-renders") / f"density-{density}.png"
        assert p.read_bytes().startswith(b"\x89PNG\r\n\x1a\n"), p
    print("Compose reference: 2 executed rendering tests, 0 failures/errors/skips")
    PY
  '';
  postInstall = (previousAttrs.postInstall or "") + ''
    mkdir -p "$out/rendered-previews"
    cp shared/build/reference-renders/density-{1,2}.png "$out/rendered-previews/"
    jar tf "$out/archives/shared/shared-jvm-1.0.0.jar" | grep -Fx example/shared/ReferenceCardKt.class
    jar tf "$out/application/lib/runtime-desktop-1.9.0.jar" | grep -Fx androidx/compose/runtime/Composer.class
  '';
})
