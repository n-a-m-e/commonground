# Native Nixpkgs Gradle and npm dependency caches. Production and test distributions stay separate.
{ lib, callPackage, fetchNpmDeps, fetchurl, prefetch-npm-deps, gradle, jdk, python312, nodejs, runtimeShell,
  binaryen, tor, src, depsFile, lockDir,
  conformance ? false, matrix ? false, dependencyCache ? null, torNative ? null, webpack ? matrix, jvmOnly ? false }:
let
  npmLock = lockDir + "/package-lock.json";
  npmCache = fetchNpmDeps {
    src = lockDir;
    hash = lib.removeSuffix "\n" (builtins.readFile (lockDir + "/cache.hash"));
    fetcherVersion = 1;
  };
  # Kotlin's standard tooling task ships its own npm lock; record the actual
  # resulting lock in candidate CI and reuse native fetchNpmDeps for offline replay.
  toolingDir = lockDir + "/tooling";
  toolingCache = if webpack && builtins.pathExists (toolingDir + "/cache.hash") then fetchNpmDeps {
    src = toolingDir;
    hash = lib.removeSuffix "\n" (builtins.readFile (toolingDir + "/cache.hash"));
    fetcherVersion = 1;
  } else null;
  sqlWorker = fetchurl {
    url = "https://raw.githubusercontent.com/sqldelight/sqldelight/fbfb075189298949e4e11a2559f272518903fe55/drivers/web-worker-driver/sqljs/sqljs.worker.js";
    hash = "sha256-F8Ucdb6z3x8JXaaLyDajMShybNqgjglpc8ScyYH1fhc=";
  };
  dist = "webApp/build/dist/wasmJs/productionExecutable";
  webTask = ":webApp:wasmJsBrowserDistribution";
  testTasks = ":core:jvmTest :sqlProbe:jvmTest :sqlProbe:wasmJsBrowserDistribution";
  matrixJvmTasks = ":matrixProbe:jvmTest :matrixProbe:stageTorRouteProbe";
  matrixTasks = matrixJvmTasks + " :matrixProbe:wasmJsBrowserDistribution";
  matrixDist = "tests/integration/matrix/build/dist/wasmJs/productionExecutable";
  recordingTasks = webTask + " " + testTasks + " :server:installDist :server:test";
in (callPackage ./gradle-package.nix {}) depsFile (finalAttrs: {
  pname = if jvmOnly then "commonground-matrix-jvm-candidate" else if matrix then "commonground-matrix-candidate" else if conformance then "commonground-web-conformance" else "commonground-compose-catalogue";
  inherit src;
  nativeBuildInputs = [ gradle jdk python312 nodejs binaryen ] ++ lib.optional matrix tor ++ lib.optional webpack prefetch-npm-deps;
  passthru = { inherit npmCache; };
  gradleBuildTask = if jvmOnly then matrixJvmTasks else if matrix then matrixTasks else if conformance then testTasks else webTask;
  gradleUpdateTask = if matrix then matrixTasks else if webpack then webTask else recordingTasks;
  gradleFlags = [
    "--stacktrace" "--no-configuration-cache" "--no-build-cache"
    "--no-parallel" "--max-workers=2"
    "-Pkotlin.incremental=false" "-Pkotlin.incremental.js=false"
    "-Dfile.encoding=UTF-8" "-Duser.language=en" "-Duser.country=US" "-Duser.timezone=UTC"
    "-Porg.gradle.java.installations.auto-download=false"
    "-Porg.gradle.java.installations.auto-detect=false"
    "-Porg.gradle.java.installations.paths=${jdk.home}"
    "-Pkotlin.js.nodeJsToolchainMode=preinstalled"
    "-Pkotlin.js.nodeJsToolchainPreinstalledExecutable=${nodejs}/bin/node"
  ] ++ lib.optional matrix "-Pcg.scope=matrix" ++ lib.optional (webpack && !matrix) "-Pcg.webpack=true";
  postPatch = ''
    cat ${../tools/build/wasm-tools.gradle.kts} >> build.gradle.kts
    printf '\n%s\n' 'kotlin.js.yarn=false' >> gradle.properties
    ${lib.optionalString (webpack && !matrix) ''
      substituteInPlace webApp/src/wasmJsMain/resources/index.html \
        --replace-fail '<script src="./importmap-loader.js"></script>' "" \
        --replace-fail '<script type="module" src="./commonground.mjs"></script>' '<script defer src="./commonground.js"></script>'
    ''}
    mkdir -p kotlin-js-store/wasm
    cp ${npmLock} kotlin-js-store/wasm/package-lock.json
    chmod u+w kotlin-js-store/wasm/package-lock.json
  '';
  preBuild = ''
    ${lib.optionalString matrix ''
      # Use the source-built library via upstream's existing JVM resource loader.
      export CG_TOR_NATIVE_LIBRARY="${torNative}/lib/libtorkmp.so"
      install -Dm644 "$CG_TOR_NATIVE_LIBRARY" tests/integration/matrix/src/jvmTest/resources/tor-kmp/native/linux-x86-64/libtorkmp.so
    ''}

    export TZ=UTC LC_ALL=C.UTF-8 LANG=C.UTF-8
    export BINARYEN_CORES=1
    export CG_NODE="${nodejs}/bin/node"
    "$CG_NODE" --version
    export CG_BINARYEN="${binaryen}/bin/wasm-opt"
    "$CG_BINARYEN" --version
    export CG_OFFLINE_NPM=1
    ${lib.optionalString webpack ''
      export CG_MATRIX_WEBPACK=1
    '' }
    export npm_config_cache="$(mktemp -d)"
    cp -r ${npmCache}/. "$npm_config_cache/"
    chmod -R u+w "$npm_config_cache"
    ${lib.optionalString (webpack && toolingCache != null) ''
      cp -r ${toolingCache}/. "$npm_config_cache/"
      chmod -R u+w "$npm_config_cache"
      export CG_TOOLING_LOCK="${toolingDir}/package-lock.json"
      # Reuse Nixpkgs npm Git-dependency handling (Karma fork in Kotlin tooling).
      # Its patched pacote uses the nested upstream lock rather than npm install
      # resolving a fresh dev-dependency graph. No network or integrity bypass.
      export NIX_NODEJS_BUILDNPMPACKAGE=1
      export prefetchNpmDeps="${prefetch-npm-deps}/bin/prefetch-npm-deps"
      export npmDeps="${toolingCache}" CACHE_MAP_PATH="$TMPDIR/tooling-cache-map"
      "$prefetchNpmDeps" --map-cache
    '' }
    ${lib.optionalString (webpack && toolingCache == null) ''
      echo "Webpack tooling lock must be recorded first" >&2
      exit 1
    '' }
    export npm_config_offline=true npm_config_audit=false npm_config_fund=false npm_config_ignore_scripts=true
    export npm_config_update_notifier=false
    npm --version
    if command -v yarn >/dev/null; then
      echo "Unexpected Yarn in npm-only environment" >&2; exit 1
    fi
    if [ "''${IN_GRADLE_UPDATE_DEPS:-0}" != 1 ]; then
      python3 -c 'import json,sys; assert any(not k.startswith("!") for k in json.load(open(sys.argv[1]))), "Gradle dependency lock not recorded"' "${depsFile}"
    fi
  '';
  installPhase = ''
    runHook preInstall
    cmp kotlin-js-store/wasm/package-lock.json "${npmLock}"
    ${lib.optionalString (!webpack && !jvmOnly) ''
    mkdir -p "$TMPDIR/importmap-tests"
    cp ${../tools/build/canonical-importmap.py} "$TMPDIR/importmap-tests/canonical-importmap.py"
    cp ${../tools/build/test-canonical-importmap.py} "$TMPDIR/importmap-tests/test-canonical-importmap.py"
    python3 "$TMPDIR/importmap-tests/test-canonical-importmap.py"
    # Kotlin emits import maps using an unspecified map iteration order.
    # Canonicalise only the parsed import mapping before assembling the output.
    python3 ${../tools/build/canonical-importmap.py} ${if conformance then "shared/data/build/dist/wasmJs/productionExecutable" else dist}/importmap-loader.js
    '' }
    mkdir -p "$out"
    ${lib.optionalString (!conformance && !matrix) ''
      test -s ${dist}/index.html
      ${if webpack then ''
        test -s ${dist}/commonground.js
      '' else ''
        test -s ${dist}/commonground.mjs
        test -s ${dist}/importmap-loader.js
      ''}
      find ${dist} -type f -name '*.wasm' -print -quit | grep -q .
      cp -r ${dist}/. "$out/"
      test ! -e "$out/sql-probe"
      test ! -e "$out/sqlprobe.mjs"
    ''}
    ${lib.optionalString conformance ''
      python3 ${../tools/build/check-junit.py} core/build/test-results/jvmTest \
        commonground.catalogue.CatalogueModelTest \
        commonground.model.ConnectedScenarioTest#bothMembershipsRequiredBeforeRequest \
        commonground.model.ConnectedScenarioTest#bothApprovalsRequiredBeforeMessaging \
        commonground.model.ConnectedScenarioTest#declineIsTerminalInTheExistingSimulation \
        commonground.model.ConnectedScenarioTest#revocationPreventsNewMessagesWithoutErasingExistingHistory
      python3 ${../tools/build/check-junit.py} shared/data/build/test-results/jvmTest \
        commonground.probe.db.DatabaseTest#generatedQueriesAndTransactionRollback \
        commonground.probe.db.DatabaseTest#persistsAfterReopening \
        commonground.probe.db.DatabaseTest#migratesVersionOneDatabaseAndPreservesData
      test -s shared/data/build/dist/wasmJs/productionExecutable/sqlprobe.mjs
      mkdir -p "$out/sql-probe"
      cp -r shared/data/build/dist/wasmJs/productionExecutable/. "$out/sql-probe/"
      printf '%s\n' 'Actual CommonGround core tests passed' > "$out/core-tests.txt"
      printf '%s\n' 'SQLDelight JVM database tests passed' > "$out/sql-jvm-tests.txt"
      python3 ${../tools/build/prepare-sql-worker.py} ${sqlWorker} build/wasm/node_modules "$out/sql-probe"
      cp ${../tools/build/sql-worker-LICENSE.txt} "$out/sql-probe/LICENSE-sqldelight.txt"
      printf '%s\n' 'SQLDelight 2.2.1 (Apache-2.0), commit fbfb075189298949e4e11a2559f272518903fe55; worker packaging adapted for local classic-script loading and relative Wasm URL.' > "$out/sql-probe/NOTICE-sqldelight.txt"
    ''}
    ${lib.optionalString matrix ''
      python3 ${../tools/build/check-junit.py} tests/integration/matrix/build/test-results/jvmTest \
        commonground.matrix.MatrixProbeTest \
        commonground.matrix.TorTransportTest#unavailableProxyNeverConnectsDirectly \
        commonground.matrix.TorTransportTest#hostnameSentToSocksAndRejectionPropagates \
        commonground.matrix.TorTransportTest#matrixResponseTravelsThroughSocksFixture \
        commonground.matrix.TorTransportTest#realTorWithDisabledNetworkNeverFallsBack \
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
      ${lib.optionalString (!jvmOnly) ''
        test -s ${matrixDist}/matrixprobe.js
        find ${matrixDist} -type f -name '*.wasm' -print -quit | grep -q .
        mkdir -p "$out/matrix-probe"
        cp -r ${matrixDist}/. "$out/matrix-probe/"
      ''}
      printf '%s\n' 'Matrix API, SOCKS controls, upstream Tor engine and source-built JNI JVM candidate tests passed' > "$out/matrix-tests.txt"
    ''}
    runHook postInstall
  '';
} // lib.optionalAttrs (dependencyCache != null) { mitmCache = dependencyCache; })
