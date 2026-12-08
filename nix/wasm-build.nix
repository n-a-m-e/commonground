# Native Nixpkgs Gradle and NPM dependency caches for both Kotlin/Wasm builds.
{ lib, stdenvNoCC, fetchNpmDeps, fetchurl, gradle, jdk, python312, nodejs,
  binaryen, callPackage, src, lockDir, reference ? false,
  conformance ? false, dependencyCache ? null }:
let
  wasmConfig = callPackage ./wasm-config.nix { inherit nodejs binaryen; };
  depsFile = lockDir + "/deps.json";
  npmDir = lockDir + "/npm";
  npmLock = npmDir + "/package-lock.json";
  npmCache = fetchNpmDeps {
    src = npmDir;
    hash = lib.removeSuffix "\n" (builtins.readFile (npmDir + "/cache.hash"));
    fetcherVersion = 1;
  };
  # Exact SQLDelight 2.2.1 source, verified against upstream Git blob
  # 6c7465f3046479d18da3bc60eac002dd719bfe90. Its npm package has no module/main/index.
  sqlWorker = fetchurl {
    url = "https://raw.githubusercontent.com/sqldelight/sqldelight/fbfb075189298949e4e11a2559f272518903fe55/drivers/web-worker-driver/sqljs/sqljs.worker.js";
    hash = "sha256-F8Ucdb6z3x8JXaaLyDajMShybNqgjglpc8ScyYH1fhc=";
  };
  dist = "webApp/build/dist/wasmJs/productionExecutable";
  module = if reference then "reference" else "commonground";
  webTask = ":webApp:wasmJsBrowserDistribution";
  testTasks = ":core:jvmTest :sqlProbe:wasmJsBrowserDistribution :matrixProbe:jvmTest :matrixProbe:wasmJsBrowserDistribution";
  recordingTasks = webTask + lib.optionalString (!reference) (" " + testTasks);
  task = if conformance then testTasks else webTask;
in stdenvNoCC.mkDerivation (finalAttrs: {
  pname = if reference then "commonground-wasm-reference-npm" else if conformance then "commonground-web-conformance" else "commonground-compose-catalogue";
  version = "0.1.0";
  inherit src;
  nativeBuildInputs = [ gradle jdk python312 nodejs binaryen ];
  mitmCache = if dependencyCache != null then dependencyCache else
    gradle.fetchDeps { pkg = finalAttrs.finalPackage; data = depsFile; };
  passthru = { inherit npmCache; };
  gradleBuildTask = task;
  # The normal package records the entire workspace once, including test tasks.
  gradleUpdateTask = recordingTasks;
  gradleFlags = [
    "--stacktrace" "--no-configuration-cache" "--no-build-cache"
    "-Porg.gradle.java.installations.auto-download=false"
    "-Porg.gradle.java.installations.auto-detect=false"
    "-Porg.gradle.java.installations.paths=${jdk.home}"
  ];
  postPatch = ''
    source ${wasmConfig}
    configureWasmSource ${if reference then "reference" else "web"}
    mkdir -p kotlin-js-store/wasm
    cp ${npmLock} kotlin-js-store/wasm/package-lock.json
    chmod u+w kotlin-js-store/wasm/package-lock.json
  '';
  preBuild = ''
    source ${wasmConfig}
    configureWasmEnvironment
    "$CG_NODE" --version
    "$CG_BINARYEN" --version
    export CG_OFFLINE_NPM=1
    export npm_config_cache="${npmCache}"
    export npm_config_offline=true
    npm --version
    if command -v yarn >/dev/null; then
      echo "Unexpected Yarn in npm-only environment" >&2; exit 1
    fi
    if [ "''${IN_GRADLE_UPDATE_DEPS:-0}" != 1 ]; then
      python3 ${./check-locks.py} "${depsFile}" --npm-dir "${npmDir}"
    fi
  '';
  installPhase = ''
    runHook preInstall
    cmp kotlin-js-store/wasm/package-lock.json "${npmLock}"
    mkdir -p "$out"
    ${lib.optionalString (!conformance) ''
      test -s ${dist}/index.html
      test -s ${dist}/${module}.mjs
      test -s ${dist}/importmap-loader.js
      find ${dist} -type f -name '*.wasm' -print -quit | grep -q .
      cp -r ${dist}/. "$out/"
      test ! -e "$out/sql-probe"
      test ! -e "$out/sqlprobe.mjs"
      test ! -e "$out/matrix-probe"
      test ! -e "$out/matrixprobe.mjs"
    ''}
    ${lib.optionalString conformance ''
      # Require actual application tests, not merely a successful Gradle invocation.
      python3 - <<'PY'
import xml.etree.ElementTree as ET
from pathlib import Path
for name in ("commonground.catalogue.CatalogueModelTest", "commonground.model.ConnectedScenarioTest"):
    suite = ET.parse(Path("core/build/test-results/jvmTest") / ("TEST-" + name + ".xml")).getroot()
    assert int(suite.attrib["tests"]) == 4, (name, suite.attrib)
    assert all(int(suite.attrib.get(k, "0")) == 0 for k in ("failures", "errors", "skipped")), suite.attrib
print("Actual CommonGround core: 8 tests executed, no failures/errors/skips")
suite = ET.parse(Path("matrixProbe/build/test-results/jvmTest/TEST-commonground.matrix.MatrixProbeTest.xml")).getroot()
assert int(suite.attrib["tests"]) == 2, suite.attrib
assert all(int(suite.attrib.get(k, "0")) == 0 for k in ("failures", "errors", "skipped")), suite.attrib
print("Trixnity JVM: 2 tests executed, no failures/errors/skips")
PY
      test -s sqlProbe/build/dist/wasmJs/productionExecutable/sqlprobe.mjs
      test -s matrixProbe/build/dist/wasmJs/productionExecutable/matrixprobe.mjs
      mkdir -p "$out/matrix-probe"
      cp -r matrixProbe/build/dist/wasmJs/productionExecutable/. "$out/matrix-probe/"
      printf '%s\n' '2 Matrix API JVM tests passed' > "$out/matrix-tests.txt"
      mkdir -p "$out/sql-probe"
      cp -r sqlProbe/build/dist/wasmJs/productionExecutable/. "$out/sql-probe/"
      printf '%s\n' '8 actual CommonGround core tests passed' > "$out/core-tests.txt"
      # Use the exact upstream worker protocol and npm-locked SQL.js binary.
      # Classic worker needs explicit local loading, not a document import map.
      python3 ${./prepare-sql-worker.py} ${sqlWorker} build/wasm/node_modules "$out/sql-probe"
      cp ${./sql-worker-LICENSE.txt} "$out/sql-probe/LICENSE-sqldelight.txt"
      printf '%s\n' 'SQLDelight 2.2.1 (Apache-2.0), commit fbfb075189298949e4e11a2559f272518903fe55; worker packaging adapted for local classic-script loading and relative Wasm URL.' > "$out/sql-probe/NOTICE-sqldelight.txt"
    ''}
    runHook postInstall
  '';
})
