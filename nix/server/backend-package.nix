# Native Gradle packaging based on COM-60's independently rebuilt JVM reference.
{ stdenvNoCC, gradle, jdk, python3, makeWrapper, src }:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "commonground-server";
  version = "0.1.0";
  inherit src;
  # Unpack the whole workspace writable, then enter the server build.
  sourceRoot = "source";
  postPatch = ''
    cd server
  '';
  nativeBuildInputs = [ gradle jdk python3 makeWrapper ];
  JAVA_HOME = jdk.home;
  # Initial candidate copied from the verified split reference; verify against
  # this narrower project before claiming the backend build is verified.
  mitmCache = gradle.fetchDeps {
    pkg = finalAttrs.finalPackage;
    data = ./backend-deps.json;
  };
  gradleBuildTask = "installDist";
  gradleCheckTask = "test";
  gradleUpdateTask = "installDist test";
  doCheck = true;
  gradleFlags = [
    "--no-configuration-cache" "--no-build-cache" "--no-watch-fs"
    "-Porg.gradle.java.installations.auto-download=false"
    "-Porg.gradle.java.installations.auto-detect=false"
    "-Porg.gradle.java.installations.paths=${jdk.home}"
  ];
  preBuild = ''
    export HOME="$TMPDIR/home"
    mkdir -p "$HOME"
  '';
  postCheck = ''
    python3 - <<'PY'
    import xml.etree.ElementTree as ET
    s = ET.parse("build/test-results/test/TEST-commonground.server.ServerTest.xml").getroot()
    assert int(s.attrib["tests"]) == 2
    assert all(int(s.attrib.get(k, 0)) == 0 for k in ("failures", "errors", "skipped"))
    PY
  '';
  installPhase = ''
    runHook preInstall
    mkdir -p "$out/lib" "$out/bin"
    cp build/install/commonground-server/lib/*.jar "$out/lib/"
    makeWrapper ${jdk}/bin/java "$out/bin/commonground-server" \
      --add-flags "-cp $out/lib/* commonground.server.MainKt"
    python3 - "$out/lib" <<'PY'
    import pathlib, sys, zipfile
    for p in pathlib.Path(sys.argv[1]).glob("*.jar"):
        with zipfile.ZipFile(p) as jar:
            assert not any(n.startswith(("androidx/compose/", "org/jetbrains/skia/", "org/jetbrains/skiko/", "org/sqlite/")) for n in jar.namelist()), p
    PY
    runHook postInstall
  '';
})
