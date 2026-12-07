"""Isolate the web target of the pinned official multiplatform template.

Do not alter webApp, UI source, dependency versions or generated resources.
Fail if the expected upstream declarations change.
"""
from pathlib import Path


def replace_once(text, old, new=""):
    if text.count(old) != 1:
        raise RuntimeError(f"Upstream template changed: expected one {old!r}")
    return text.replace(old, new, 1)


settings = Path("settings.gradle.kts")
text = settings.read_text()
for project in ("androidApp", "desktopApp"):
    text = replace_once(text, f'include(":{project}")\n')
settings.write_text(text)

root = Path("build.gradle.kts")
text = root.read_text()
for plugin in ("androidApplication", "androidMultiplatformLibrary", "kotlinJvm"):
    text = replace_once(text, f"    alias(libs.plugins.{plugin}) apply false\n")
root.write_text(text)

shared = Path("shared/build.gradle.kts")
text = shared.read_text()
text = replace_once(text, "import org.jetbrains.kotlin.gradle.dsl.JvmTarget\n")
text = replace_once(text, "    alias(libs.plugins.androidMultiplatformLibrary)\n")
start = text.index("    listOf(\n        iosArm64(),")
end = text.index("    wasmJs {", start)
text = text[:start] + text[end:]
start = text.index("    android {")
end = text.index("    sourceSets {", start)
text = text[:start] + text[end:]
shared.write_text(text)

# Kotlin 2.5.0 native ES-module distribution. Both targets must agree.
for name in ("shared", "webApp"):
    script = Path(name) / "build.gradle.kts"
    text = script.read_text()
    text = ("import org.jetbrains.kotlin.gradle.ExperimentalWasmDsl\n"
            "import org.jetbrains.kotlin.gradle.dsl.KotlinBrowserBundler\n" + text)
    text = replace_once(text, "    wasmJs {\n", "    @OptIn(ExperimentalWasmDsl::class)\n    wasmJs {\n")
    browser = "        browser(bundler = KotlinBrowserBundler.NONE)\n"
    if name == "webApp":
        browser = '        outputModuleName = "reference"\n' + browser
    text = replace_once(text, "        browser()\n", browser)
    script.write_text(text)
html = Path("webApp/src/wasmJsMain/resources/index.html")
html.write_text(replace_once(html.read_text(),
    '<script type="application/javascript" src="webApp.js"></script>',
    '<script src="./importmap-loader.js"></script>\n    <script type="module" src="./reference.mjs"></script>'))
with Path("gradle.properties").open("a") as output:
    output.write("\nkotlin.js.nodeJsToolchainMode=preinstalled\n")
