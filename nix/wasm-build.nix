# Native Nixpkgs Gradle and NPM dependency caches for both Kotlin/Wasm builds.
{ lib, stdenvNoCC, fetchNpmDeps, gradle, jdk, python312, nodejs,
  binaryen, callPackage, src, lockDir, reference ? false }:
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
  dist = "webApp/build/dist/wasmJs/productionExecutable";
  module = if reference then "reference" else "commonground";
  task = if reference then ":webApp:wasmJsBrowserDistribution" else ":webApp:wasmJsBrowserDistribution :core:jvmTest :sqlProbe:wasmJsBrowserDistribution";
in stdenvNoCC.mkDerivation (finalAttrs: {
  pname = if reference then "commonground-wasm-reference-npm" else "commonground-compose-catalogue";
  version = "0.1.0";
  inherit src;
  nativeBuildInputs = [ gradle jdk python312 nodejs binaryen ];
  mitmCache = gradle.fetchDeps { pkg = finalAttrs.finalPackage; data = depsFile; };
  passthru = { inherit npmCache; };
  gradleBuildTask = task;
  gradleUpdateTask = task;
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
    test -s ${dist}/index.html
    test -s ${dist}/${module}.mjs
    test -s ${dist}/importmap-loader.js
    find ${dist} -type f -name '*.wasm' -print -quit | grep -q .
    mkdir -p "$out"
    cp -r ${dist}/. "$out/"
    ${lib.optionalString (!reference) ''
      # Require actual application tests, not merely a successful Gradle invocation.
      python3 - <<'PY'
import xml.etree.ElementTree as ET
from pathlib import Path
for name in ("commonground.catalogue.CatalogueModelTest", "commonground.model.ConnectedScenarioTest"):
    suite = ET.parse(Path("core/build/test-results/jvmTest") / ("TEST-" + name + ".xml")).getroot()
    assert int(suite.attrib["tests"]) == 4, (name, suite.attrib)
    assert all(int(suite.attrib.get(k, "0")) == 0 for k in ("failures", "errors", "skipped")), suite.attrib
print("Actual CommonGround core: 8 tests executed, no failures/errors/skips")
PY
      mkdir -p "$out/sql-probe"
      cp -r sqlProbe/build/dist/wasmJs/productionExecutable/. "$out/sql-probe/"
      # Use the exact npm-locked upstream worker protocol and SQL.js binary.
      # Classic worker needs explicit local loading, not a document import map.
      python3 ${./prepare-sql-worker.py} build/wasm/node_modules "$out/sql-probe"
    ''}
    runHook postInstall
  '';
})
