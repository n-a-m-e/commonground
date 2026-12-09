# Native Gradle packaging based on COM-60's independently rebuilt JVM reference.
{ lib, callPackage, gradle, jdk, python3, makeWrapper, src,
  depsFile, dependencyCache ? null }:
(callPackage ../gradle-package.nix {}) depsFile (finalAttrs: {
  pname = "commonground-server";
  inherit src;
  sourceRoot = "source";
  nativeBuildInputs = [ gradle jdk python3 makeWrapper ];
  JAVA_HOME = jdk.home;
  gradleBuildTask = ":server:installDist";
  gradleCheckTask = ":server:test";
  gradleUpdateTask = ":server:installDist :server:test";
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
    python3 ${../../tools/build/check-junit.py} server/build/test-results/test \
      commonground.server.ServerTest#healthAndReadiness \
      commonground.server.ServerTest#dependencyFailure
  '';
  installPhase = ''
    runHook preInstall
    # Consume Gradle's standard distribution and generated Unix launcher.
    mkdir -p "$out"
    cp -r server/build/install/commonground-server/. "$out/"
    patchShebangs "$out/bin"
    wrapProgram "$out/bin/commonground-server" --set JAVA_HOME "${jdk.home}"
    python3 - "$out/lib" <<'PY'
    import pathlib, sys, zipfile
    for p in pathlib.Path(sys.argv[1]).glob("*.jar"):
        with zipfile.ZipFile(p) as jar:
            assert not any(n.startswith(("androidx/compose/", "org/jetbrains/skia/", "org/jetbrains/skiko/", "org/sqlite/")) for n in jar.namelist()), p
    PY
    runHook postInstall
  '';
} // lib.optionalAttrs (dependencyCache != null) { mitmCache = dependencyCache; })
