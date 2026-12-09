# Native Matrix compatibility only; no browser toolchain or npm dependency.
{ callPackage, gradle, jdk, python3, runtimeShell, src, depsFile, torNative, dependencyCache }:
(callPackage ./gradle-package.nix {}) depsFile (finalAttrs: {
  pname = "commonground-matrix-candidate";
  inherit src;
  nativeBuildInputs = [ gradle jdk python3 ];
  JAVA_HOME = jdk.home;
  gradleBuildTask = ":matrixProbe:jvmTest :matrixProbe:stageTorRouteProbe";
  gradleUpdateTask = finalAttrs.gradleBuildTask;
  gradleFlags = [
    "--no-configuration-cache" "--no-build-cache"
    "--no-parallel" "--max-workers=2"
    "-Porg.gradle.java.installations.auto-download=false"
    "-Porg.gradle.java.installations.auto-detect=false"
    "-Porg.gradle.java.installations.paths=${jdk.home}"
  ];
  preBuild = ''
    export CG_TOR_NATIVE_LIBRARY="${torNative}/lib/libtorkmp.so"
    install -Dm644 "$CG_TOR_NATIVE_LIBRARY" tests/integration/matrix/src/jvmTest/resources/tor-kmp/native/linux-x86-64/libtorkmp.so
  '';
  installPhase = ''
    runHook preInstall
      python3 ${../tools/build/check-junit.py} tests/integration/matrix/build/test-results/jvmTest \
        commonground.matrix.MatrixProbeTest \
        commonground.matrix.UpstreamTorEngineTest#upstreamLoaderUsesRebuiltNativeLibrary \
        commonground.matrix.UpstreamTorEngineTest#closedTorNeverFallsBack
      mkdir -p "$out/tor-route-probe/lib"
      cp tests/integration/matrix/build/tor-route-probe/*.jar "$out/tor-route-probe/lib/"
      install -Dm644 "$CG_TOR_NATIVE_LIBRARY" "$out/tor-route-probe/native/tor-kmp/native/linux-x86-64/libtorkmp.so"
      cat > "$out/tor-route-probe/run" <<EOF
#!${runtimeShell}
exec ${jdk}/bin/java -cp "$out/tor-route-probe/native:$out/tor-route-probe/lib/*" commonground.matrix.TorRouteProbeKt
EOF
      chmod +x "$out/tor-route-probe/run"
      cat > "$out/tor-route-probe/run-messaging-fixture" <<EOF
#!${runtimeShell}
exec ${jdk}/bin/java -cp "$out/tor-route-probe/lib/*" commonground.matrix.SynapseMessagingFixtureKt "\$@"
EOF
      chmod +x "$out/tor-route-probe/run-messaging-fixture"

    printf '%s\n' 'Matrix API, upstream Tor fail-closed and source-built JNI JVM candidate tests passed' > "$out/matrix-tests.txt"
    runHook postInstall
  '';
  mitmCache = dependencyCache;
})
