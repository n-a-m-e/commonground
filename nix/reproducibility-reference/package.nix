# Native Nixpkgs hooks only; the upstream Gradle project is unchanged.
{ stdenvNoCC, gradle, jdk21, python3, src }:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "commonground-kotlin-reference";
  version = "0.1.0";
  inherit src;
  nativeBuildInputs = [ gradle jdk21 python3 ];
  JAVA_HOME = jdk21.home;
  mitmCache = gradle.fetchDeps {
    pkg = finalAttrs.finalPackage;
    data = ./deps.json;
  };
  gradleBuildTask = "assemble :app:installDist :core:publishToMavenLocal :shared:publishToMavenLocal";
  gradleCheckTask = "check";
  gradleUpdateTask = finalAttrs.gradleBuildTask + " " + finalAttrs.gradleCheckTask;
  doCheck = true;
  gradleFlags = [
    "--no-configuration-cache"
    "--no-build-cache"
    "--no-watch-fs"
    "-Porg.gradle.java.installations.auto-download=false"
    "-Porg.gradle.java.installations.auto-detect=false"
    "-Porg.gradle.java.installations.paths=${jdk21.home}"
    "-Dorg.gradle.java.home=${jdk21.home}"
  ];
  preBuild = ''
    export HOME="$TMPDIR/home"
    mkdir -p "$HOME" "$TMPDIR/maven"
    gradleFlagsArray+=("-Dmaven.repo.local=$TMPDIR/maven")
    if [ "''${IN_GRADLE_UPDATE_DEPS:-0}" != 1 ]; then
      python3 -c 'import json,sys; assert any(not k.startswith("!") for k in json.load(open(sys.argv[1]))), "Unrecorded dependency manifest"' ${./deps.json}
    fi
  '';
  installPhase = ''
    runHook preInstall
    mkdir -p "$out/archives"/{app,core,shared} "$out/application" "$out/maven/example"
    for module in app core shared; do
      cp "$module"/build/libs/*.jar "$out/archives/$module/"
    done
    cp app/build/distributions/* "$out/archives/app/"
    cp -r app/build/install/app/. "$out/application/"
    # Only immutable published version directories are release artifacts.
    # Maven's mutable local repository index is deliberately not shipped.
    for module in core shared shared-jvm; do
      mkdir -p "$out/maven/example/$module"
      cp -r "$TMPDIR/maven/example/$module/1.0.0" "$out/maven/example/$module/"
    done
    test "$(java -cp "$out/application/lib/*" example.app.MainKt)" = "Hello, Nix!"
    jar tf "$out/archives/core/core-1.0.0.jar" | grep -Fx example/core/GreeterKt.class
    jar tf "$out/archives/shared/shared-jvm-1.0.0.jar" | grep -Fx example/shared/PunctuationKt.class
    runHook postInstall
  '';
})
