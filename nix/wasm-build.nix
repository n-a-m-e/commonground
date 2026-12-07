# Shared native Kotlin/Wasm packaging. Pkl's Gradle recorder is retained.
{ lib, stdenvNoCC, fetchurl, linkFarm, gradle, jdk17, python312, nodejs,
  yarn, binaryen, src, depsFile, lockDir, reference ? false, sourceRevision ? "local build" }:
let
  ready = builtins.pathExists (lockDir + "/yarn.lock") && builtins.pathExists (lockDir + "/yarn.json");
  entries = if ready then lib.importJSON (lockDir + "/yarn.json") else [];
  mirror = linkFarm "commonground-native-yarn-mirror" (map (entry: {
    inherit (entry) name;
    path = fetchurl {
      name = "yarn-package.tgz";
      inherit (entry) url hash;
    };
  }) entries);
  dist = (lib.optionalString reference "webApp/") + "build/dist/wasmJs/productionExecutable";
  module = if reference then "reference" else "commonground";
  task = if reference then ":webApp:wasmJsBrowserDistribution" else "generateCatalogue wasmJsBrowserDistribution";
in stdenvNoCC.mkDerivation (finalAttrs: {
  pname = if reference then "commonground-wasm-reference" else "commonground-compose-catalogue";
  version = "0.1.0";
  inherit src;
  nativeBuildInputs = [ gradle jdk17 python312 nodejs yarn binaryen ];
  mitmCache = gradle.fetchDeps { pkg = finalAttrs.finalPackage; data = depsFile; };
  gradleBuildTask = task;
  gradleUpdateTask = task;
  gradleFlags = [
    "--stacktrace" "--no-configuration-cache" "--no-build-cache"
    "-Porg.gradle.java.installations.auto-download=false"
    "-Dorg.gradle.java.home=${jdk17}"
    "-Pkotlin.js.nodeJsToolchainMode=preinstalled"
    "-Pkotlin.js.nodeJsToolchainPreinstalledExecutable=${nodejs}/bin/node"
  ];
  env.GITHUB_SHA = sourceRevision;
  env.PYTHON = "${python312}/bin/python3";
  postPatch = lib.optionalString reference ''
    python3 ${./wasm-reference/web-only.py}
  '' + ''
    cat ${./wasm-tools.gradle.kts} >> build.gradle.kts
  '' + lib.optionalString ready ''
    mkdir -p kotlin-js-store/wasm
    cp ${lockDir + "/yarn.lock"} kotlin-js-store/wasm/yarn.lock
    chmod u+w kotlin-js-store/wasm/yarn.lock
  '';
  preBuild = if ready then ''
    export CG_YARN="${yarn}/bin/yarn"
    export CG_BINARYEN="${binaryen}/bin/wasm-opt"
    "$CG_BINARYEN" --version
    export CG_OFFLINE_MIRROR="${mirror}"
    export YARN_YARN_OFFLINE_MIRROR="$CG_OFFLINE_MIRROR"
    export YARN_YARN_OFFLINE_MIRROR_PRUNING=false
    export YARN_CACHE_FOLDER="$(mktemp -d)"
    export YARN_IGNORE_SCRIPTS=true
    if [ "''${IN_GRADLE_UPDATE_DEPS:-0}" != 1 ]; then
      python3 -c 'import json,sys; assert any(not k.startswith("!") for k in json.load(open(sys.argv[1]))), "Gradle dependency lock not recorded"' "${depsFile}"
    fi
  '' else ''
    echo "Missing reviewed Yarn locks. Run the lock-update procedure first." >&2
    exit 1
  '';
  installPhase = ''
    runHook preInstall
    cmp kotlin-js-store/wasm/yarn.lock "${if ready then lockDir + "/yarn.lock" else depsFile}"
    test -s ${dist}/index.html
    test -s ${dist}/${module}.mjs
    test -s ${dist}/importmap-loader.js
    find ${dist} -type f -name '*.wasm' -print -quit | grep -q .
  '' + (if reference then ''
    mkdir -p "$out"
    cp -r ${dist}/. "$out/"
  '' else ''
    mkdir -p "$out/gallery" "$out/data"
    cp -r ${dist}/. "$out/gallery/"
    cp build/generated/catalogue/catalogue.json "$out/data/"
  '') + ''
    runHook postInstall
  '';
})
