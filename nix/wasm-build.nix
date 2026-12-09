# Native Nixpkgs Gradle and npm dependency caches. Production and test distributions stay separate.
{ lib, callPackage, fetchNpmDeps, fetchurl, gradle, jdk, python312, nodejs,
  binaryen, tor, src, depsFile, lockDir, reference ? false,
  conformance ? false, matrix ? false, dependencyCache ? null, torNative ? null }:
let
  npmLock = lockDir + "/package-lock.json";
  npmCache = fetchNpmDeps {
    src = lockDir;
    hash = lib.removeSuffix "\n" (builtins.readFile (lockDir + "/cache.hash"));
    fetcherVersion = 1;
  };
  sqlWorker = fetchurl {
    url = "https://raw.githubusercontent.com/sqldelight/sqldelight/fbfb075189298949e4e11a2559f272518903fe55/drivers/web-worker-driver/sqljs/sqljs.worker.js";
    hash = "sha256-F8Ucdb6z3x8JXaaLyDajMShybNqgjglpc8ScyYH1fhc=";
  };
  dist = "webApp/build/dist/wasmJs/productionExecutable";
  module = if reference then "reference" else "commonground";
  webTask = ":webApp:wasmJsBrowserDistribution";
  testTasks = ":core:jvmTest :sqlProbe:jvmTest :sqlProbe:wasmJsBrowserDistribution";
  matrixTasks = ":matrixProbe:jvmTest :matrixProbe:wasmJsBrowserDistribution";
  matrixDist = "tests/integration/matrix/build/dist/wasmJs/productionExecutable";
  recordingTasks = webTask + lib.optionalString (!reference) (" " + testTasks);
in (callPackage ./gradle-package.nix {}) depsFile (finalAttrs: {
  pname = if matrix then "commonground-matrix-candidate" else if reference then "commonground-wasm-reference-npm" else if conformance then "commonground-web-conformance" else "commonground-compose-catalogue";
  inherit src;
  nativeBuildInputs = [ gradle jdk python312 nodejs binaryen ] ++ lib.optional matrix tor;
  passthru = { inherit npmCache; };
  gradleBuildTask = if matrix then matrixTasks else if conformance then testTasks else webTask;
  gradleUpdateTask = if matrix then matrixTasks else recordingTasks;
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
  ] ++ lib.optional (!reference) (if matrix then "-Pcg.scope=matrix" else "-Pcg.scope=web");
  postPatch = lib.optionalString reference ''
    python3 ${./wasm-reference/web-only.py}
  '' + ''
    cat ${../tools/build/wasm-tools.gradle.kts} >> build.gradle.kts
    printf '\n%s\n' 'kotlin.js.yarn=false' >> gradle.properties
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
    export npm_config_cache="$(mktemp -d)"
    cp -r ${npmCache}/. "$npm_config_cache/"
    chmod -R u+w "$npm_config_cache"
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
    mkdir -p "$TMPDIR/importmap-tests"
    cp ${../tools/build/canonical-importmap.py} "$TMPDIR/importmap-tests/canonical-importmap.py"
    cp ${../tools/build/test-canonical-importmap.py} "$TMPDIR/importmap-tests/test-canonical-importmap.py"
    python3 "$TMPDIR/importmap-tests/test-canonical-importmap.py"
    # Kotlin emits import maps using an unspecified map iteration order.
    # Canonicalise only the parsed import mapping before assembling the output.
    python3 ${../tools/build/canonical-importmap.py} ${if matrix then matrixDist else if conformance then "shared/data/build/dist/wasmJs/productionExecutable" else dist}/importmap-loader.js
    mkdir -p "$out"
    ${lib.optionalString (!conformance && !matrix) ''
      test -s ${dist}/index.html
      test -s ${dist}/${module}.mjs
      test -s ${dist}/importmap-loader.js
      find ${dist} -type f -name '*.wasm' -print -quit | grep -q .
      cp -r ${dist}/. "$out/"
      test ! -e "$out/sql-probe"
      test ! -e "$out/sqlprobe.mjs"
    ''}
    ${lib.optionalString conformance ''
      python3 - <<'PY'
import xml.etree.ElementTree as ET
from pathlib import Path
for name in ("commonground.catalogue.CatalogueModelTest", "commonground.model.ConnectedScenarioTest"):
    suite = ET.parse(Path("core/build/test-results/jvmTest") / ("TEST-" + name + ".xml")).getroot()
    assert int(suite.attrib["tests"]) == 4, (name, suite.attrib)
    assert all(int(suite.attrib.get(k, "0")) == 0 for k in ("failures", "errors", "skipped")), suite.attrib
print("Actual CommonGround core: 8 tests executed, no failures/errors/skips")
suite = ET.parse("shared/data/build/test-results/jvmTest/TEST-commonground.probe.db.DatabaseTest.xml").getroot()
assert int(suite.attrib["tests"]) == 3, suite.attrib
assert all(int(suite.attrib.get(k, "0")) == 0 for k in ("failures", "errors", "skipped")), suite.attrib
print("SQLDelight JVM: 3 database tests passed")
PY
      test -s shared/data/build/dist/wasmJs/productionExecutable/sqlprobe.mjs
      mkdir -p "$out/sql-probe"
      cp -r shared/data/build/dist/wasmJs/productionExecutable/. "$out/sql-probe/"
      printf '%s\n' '8 actual CommonGround core tests passed' > "$out/core-tests.txt"
      printf '%s\n' '3 SQLDelight JVM database tests passed' > "$out/sql-jvm-tests.txt"
      python3 ${../tools/build/prepare-sql-worker.py} ${sqlWorker} build/wasm/node_modules "$out/sql-probe"
      cp ${../tools/build/sql-worker-LICENSE.txt} "$out/sql-probe/LICENSE-sqldelight.txt"
      printf '%s\n' 'SQLDelight 2.2.1 (Apache-2.0), commit fbfb075189298949e4e11a2559f272518903fe55; worker packaging adapted for local classic-script loading and relative Wasm URL.' > "$out/sql-probe/NOTICE-sqldelight.txt"
    ''}
    ${lib.optionalString matrix ''
      python3 - <<'PY'
import xml.etree.ElementTree as ET
from pathlib import Path
base = Path("tests/integration/matrix/build/test-results/jvmTest")
for name, count in (("MatrixProbeTest", 2), ("TorTransportTest", 4), ("UpstreamTorEngineTest", 2)):
    suite = ET.parse(base / ("TEST-commonground.matrix." + name + ".xml")).getroot()
    assert int(suite.attrib["tests"]) == count, (name, suite.attrib)
    assert all(int(suite.attrib.get(k, "0")) == 0 for k in ("failures", "errors", "skipped")), suite.attrib
PY
      test -s ${matrixDist}/matrixprobe.mjs
      test -s ${matrixDist}/matrixprobe.wasm
      mkdir -p "$out/matrix-probe"
      cp -r ${matrixDist}/. "$out/matrix-probe/"
      printf '%s\n' 'Matrix API, SOCKS controls, upstream Tor engine and source-built JNI JVM candidate tests passed' > "$out/matrix-tests.txt"
    ''}
    runHook postInstall
  '';
} // lib.optionalAttrs (dependencyCache != null) { mitmCache = dependencyCache; })
