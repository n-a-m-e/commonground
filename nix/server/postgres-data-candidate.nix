# Explicit candidate; standard Gradle distribution, same workspace lock.
{ callPackage, gradle, jdk, makeWrapper, src, depsFile, dependencyCache }:
(callPackage ../gradle-package.nix {}) depsFile (finalAttrs: {
  pname = "commonground-postgres-data-candidate";
  inherit src;
  nativeBuildInputs = [ gradle jdk makeWrapper ];
  JAVA_HOME = jdk.home;
  gradleBuildTask = ":serverData:installDist";
  gradleUpdateTask = finalAttrs.gradleBuildTask;
  gradleFlags = [
    "--no-configuration-cache" "--no-build-cache"
    "-Porg.gradle.java.installations.auto-download=false"
    "-Porg.gradle.java.installations.auto-detect=false"
    "-Porg.gradle.java.installations.paths=${jdk.home}"
  ];
  installPhase = ''
    runHook preInstall
    mkdir -p "$out"
    cp -r server/data/build/install/commonground-postgres-fixture/. "$out/"
    patchShebangs "$out/bin"
    wrapProgram "$out/bin/commonground-postgres-fixture" --set JAVA_HOME "${jdk.home}"
    runHook postInstall
  '';
  mitmCache = dependencyCache;
})
