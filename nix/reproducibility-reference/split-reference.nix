# Standard Gradle modules; Nix only supplies the environment and packages/checks outputs.
{ lib, stdenvNoCC, stdenv, gradle, jdk, python3, src, makeFontsConf,
  dejavu_fonts, fontconfig, freetype, libGL, libx11, libxext, libxi, libxrender, libxtst,
  libxrandr, libxcursor, libxfixes }:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "commonground-split-reference";
  version = "0.1.0";
  inherit src;
  nativeBuildInputs = [ gradle jdk python3 ];
  JAVA_HOME = jdk.home;
  FONTCONFIG_FILE = makeFontsConf { fontDirectories = [ dejavu_fonts ]; };
  LD_LIBRARY_PATH = lib.makeLibraryPath [
    stdenv.cc.cc.lib fontconfig freetype libGL
    libx11 libxext libxi libxrender libxtst
    libxrandr libxcursor libxfixes
  ];
  mitmCache = gradle.fetchDeps { pkg = finalAttrs.finalPackage; data = ./deps.json; };
  gradleBuildTask = "assemble :server:installDist :core:publishToMavenLocal :client:publishToMavenLocal";
  gradleCheckTask = "check";
  gradleUpdateTask = finalAttrs.gradleBuildTask + " " + finalAttrs.gradleCheckTask;
  doCheck = true;
  gradleFlags = [
    "--no-configuration-cache" "--no-build-cache" "--no-watch-fs"
    "-Porg.gradle.java.installations.auto-download=false"
    "-Porg.gradle.java.installations.auto-detect=false"
    "-Porg.gradle.java.installations.paths=${jdk.home}"
    "-Dorg.gradle.java.home=${jdk.home}"
  ];
  preBuild = ''
    export HOME="$TMPDIR/home"
    mkdir -p "$HOME" "$TMPDIR/maven"
    gradleFlagsArray+=("-Dmaven.repo.local=$TMPDIR/maven")
    if [ "''${IN_GRADLE_UPDATE_DEPS:-0}" != 1 ]; then
      python3 -c 'import json,sys; assert any(not k.startswith("!") for k in json.load(open(sys.argv[1]))), "Unrecorded dependency manifest"' ${./deps.json}
    fi
  '';
  postCheck = ''
    test -f client/src/commonMain/sqldelight/databases/1.db
    test -f client/build/tmp/verifyCommonMainReferenceDatabaseMigration/success.txt
    echo 'Native SQLDelight historical schema migration verification passed'
    python3 - <<'PY'
    import xml.etree.ElementTree as ET
    from pathlib import Path
    expected = {
        "core/build/test-results/jvmTest/TEST-example.core.GreeterTest.xml": 1,
        "core/build/test-results/jvmTest/TEST-example.shared.PunctuationTest.xml": 1,
        "server/build/test-results/test/TEST-example.app.KtorReferenceTest.xml": 3,
        "client/build/test-results/jvmTest/TEST-example.shared.ComposeRenderTest.xml": 2,
        "client/build/test-results/jvmTest/TEST-example.client.db.DatabaseTest.xml": 3,
    }
    for name, count in expected.items():
        suite = ET.parse(name).getroot()
        assert int(suite.attrib["tests"]) == count, (name, suite.attrib)
        assert all(int(suite.attrib.get(k, "0")) == 0 for k in ("failures", "errors", "skipped")), (name, suite.attrib)
    for density in (1, 2):
        p = Path("client/build/reference-renders") / f"density-{density}.png"
        assert p.read_bytes().startswith(b"\x89PNG\r\n\x1a\n"), p
    print("Split reference: 10 executed tests (2 core, 3 Ktor, 2 Compose, 3 SQLDelight), 0 failures/errors/skips")
    PY
  '';
  installPhase = ''
    runHook preInstall
    mkdir -p "$out/server" "$out/archives"/{server,core,client} "$out/maven/example" "$out/rendered-previews"
    cp -r server/build/install/server/. "$out/server/"
    cp server/build/distributions/* "$out/archives/server/"
    for module in server core client; do
      cp "$module"/build/libs/*.jar "$out/archives/$module/"
    done
    for module in core core-jvm client client-jvm; do
      mkdir -p "$out/maven/example/$module"
      cp -r "$TMPDIR/maven/example/$module/1.0.0" "$out/maven/example/$module/"
    done
    cp client/build/reference-renders/density-{1,2}.png "$out/rendered-previews/"
    test "$(java -cp "$out/server/lib/*" example.app.MainKt)" = "Hello, Nix!"
    test -f "$out/server/lib/ktor-server-netty-jvm-3.3.1.jar"
    jar tf "$out/archives/core/core-jvm-1.0.0.jar" | grep -Fx example/core/GreeterKt.class
    jar tf "$out/archives/client/client-jvm-1.0.0.jar" | grep -Fx example/shared/ReferenceCardKt.class
    jar tf "$out/archives/client/client-jvm-1.0.0.jar" | grep -Fx example/client/db/ReferenceDatabase.class
    # Enforce actual installed server separation without excluding any dependencies.
    python3 - "$out/server/lib" <<'PY'
    import pathlib, sys, zipfile
    for p in pathlib.Path(sys.argv[1]).glob("*.jar"):
        with zipfile.ZipFile(p) as jar:
            assert not any(n.startswith(("androidx/compose/", "org/jetbrains/skia/", "org/jetbrains/skiko/", "app/cash/sqldelight/", "org/sqlite/")) for n in jar.namelist()), p
    print("Server distribution contains no Compose, Skia or client SQLite/SQLDelight classes")
    PY
    runHook postInstall
  '';
})
