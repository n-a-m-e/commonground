# Shared native Kotlin/Wasm packaging. Pkl's Gradle recorder is retained.
{ lib, stdenvNoCC, fetchurl, linkFarm, gradle, jdk, python312, nodejs,
  yarn, binaryen, src, depsFile, lockDir, reference ? false, sourceRevision ? "local build",
  npmLock ? null, npmCache ? null }:
let
  useNpm = npmLock != null;
  ready = if useNpm then npmCache != null else builtins.pathExists (lockDir + "/yarn.lock") && builtins.pathExists (lockDir + "/yarn.json");
  lockName = if useNpm then "package-lock.json" else "yarn.lock";
  reviewedLock = if useNpm then npmLock else lockDir + "/yarn.lock";
  entries = if ready && !useNpm then lib.importJSON (lockDir + "/yarn.json") else [];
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
  pname = if reference && useNpm then "commonground-wasm-reference-npm" else if reference then "commonground-wasm-reference" else "commonground-compose-catalogue";
  version = "0.1.0";
  inherit src;
  nativeBuildInputs = [ gradle jdk python312 nodejs binaryen ] ++ lib.optional (!useNpm) yarn;
  mitmCache = gradle.fetchDeps { pkg = finalAttrs.finalPackage; data = depsFile; };
  gradleBuildTask = task;
  gradleUpdateTask = task;
  gradleFlags = [
    "--stacktrace" "--no-configuration-cache" "--no-build-cache"
    "-Porg.gradle.java.installations.auto-download=false"
    "-Dorg.gradle.java.home=${jdk}"
    "-Pkotlin.js.nodeJsToolchainMode=preinstalled"
    "-Pkotlin.js.nodeJsToolchainPreinstalledExecutable=${nodejs}/bin/node"
  ];
  env.GITHUB_SHA = sourceRevision;
  env.PYTHON = "${python312}/bin/python3";
  postPatch = lib.optionalString reference ''
    python3 ${./wasm-reference/web-only.py}
  '' + ''
    cat ${./wasm-tools.gradle.kts} >> build.gradle.kts
  '' + lib.optionalString useNpm ''
    printf '\n%s\n' 'kotlin.js.yarn=false' >> gradle.properties
  '' + lib.optionalString ready ''
    mkdir -p kotlin-js-store/wasm
    cp ${reviewedLock} kotlin-js-store/wasm/${lockName}
    chmod u+w kotlin-js-store/wasm/${lockName}
  '';
  preBuild = if ready then (''
    export CG_NODE="${nodejs}/bin/node"
    "$CG_NODE" --version
    export CG_BINARYEN="${binaryen}/bin/wasm-opt"
    "$CG_BINARYEN" --version
  '' + (if useNpm then ''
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
  '' else ''
    export CG_YARN="${yarn}/bin/yarn"
    export CG_OFFLINE_MIRROR="${mirror}"
    export YARN_YARN_OFFLINE_MIRROR="$CG_OFFLINE_MIRROR"
    export YARN_YARN_OFFLINE_MIRROR_PRUNING=false
    export YARN_CACHE_FOLDER="$(mktemp -d)"
    export YARN_IGNORE_SCRIPTS=true
  '') + ''
    if [ "''${IN_GRADLE_UPDATE_DEPS:-0}" != 1 ]; then
      python3 -c 'import json,sys; assert any(not k.startswith("!") for k in json.load(open(sys.argv[1]))), "Gradle dependency lock not recorded"' "${depsFile}"
    fi
  '') else ''
    echo "Missing reviewed JS locks. Run the lock-update procedure first." >&2
    exit 1
  '';
  installPhase = ''
    runHook preInstall
    cmp kotlin-js-store/wasm/${lockName} "${if ready then reviewedLock else depsFile}"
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
