# Native Gradle packaging based on COM-60's independently rebuilt JVM reference.
{ lib, callPackage, gradle, jdk, python3, makeWrapper, src,
  depsFile ? ./backend-deps.json, scope ? "backend", dependencyCache ? null }:
(callPackage ../gradle-package.nix {}) depsFile (finalAttrs: {
  pname = "commonground-server";
  inherit src;
  sourceRoot = "source";
  nativeBuildInputs = [ gradle jdk python3 makeWrapper ];
  JAVA_HOME = jdk.home;
  # Initial candidate copied from the verified split reference; verify against
  # this narrower project before claiming the backend build is verified.
  gradleBuildTask = ":server:installDist";
  gradleCheckTask = ":server:test";
  gradleUpdateTask = ":server:installDist :server:test";
  doCheck = true;
  gradleFlags = [
    "-Pcg.scope=${scope}" "--no-configuration-cache" "--no-build-cache" "--no-watch-fs"
    "-Porg.gradle.java.installations.auto-download=false"
    "-Porg.gradle.java.installations.auto-detect=false"
    "-Porg.gradle.java.installations.paths=${jdk.home}"
  ];
  preBuild = ''
    export HOME="$TMPDIR/home"
    mkdir -p "$HOME"
  '';
  postCheck = ''
    python3 ${../../tools/build/check-junit.py} server/build/test-results/test \
      commonground.server.ServerTest#healthAndReadiness \
      commonground.server.ServerTest#dependencyFailure
  '';
  installPhase = ''
    runHook preInstall
    mkdir -p "$out/lib" "$out/bin"
    cp server/build/install/commonground-server/lib/*.jar "$out/lib/"
    makeWrapper ${jdk}/bin/java "$out/bin/commonground-server" \
      --add-flags "-cp '$out/lib/*' commonground.server.MainKt"
    python3 - "$out/lib" <<'PY'
    import pathlib, sys, zipfile
    for p in pathlib.Path(sys.argv[1]).glob("*.jar"):
        with zipfile.ZipFile(p) as jar:
            assert not any(n.startswith(("androidx/compose/", "org/jetbrains/skia/", "org/jetbrains/skiko/", "org/sqlite/")) for n in jar.namelist()), p
    PY
    runHook postInstall
  '';
} // lib.optionalAttrs (dependencyCache != null) { mitmCache = dependencyCache; })
