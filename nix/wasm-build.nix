# Native Nixpkgs Gradle and NPM dependency caches for both Kotlin/Wasm builds.
{ lib, stdenvNoCC, fetchNpmDeps, gradle, jdk, python312, nodejs,
  binaryen, src, depsFile, lockDir, reference ? false }:
let
  npmLock = lockDir + "/package-lock.json";
  npmCache = fetchNpmDeps {
    src = lockDir;
    hash = lib.removeSuffix "\n" (builtins.readFile (lockDir + "/cache.hash"));
    fetcherVersion = 1;
  };
  dist = (lib.optionalString reference "webApp/") + "build/dist/wasmJs/productionExecutable";
  module = if reference then "reference" else "commonground";
  task = if reference then ":webApp:wasmJsBrowserDistribution" else "wasmJsBrowserDistribution";
in stdenvNoCC.mkDerivation (finalAttrs: {
  pname = if reference then "commonground-wasm-reference-npm" else "commonground-compose-catalogue";
  version = "0.1.0";
  inherit src;
  nativeBuildInputs = [ gradle jdk python312 nodejs binaryen ];
  mitmCache = gradle.fetchDeps { pkg = finalAttrs.finalPackage; data = depsFile; };
  gradleBuildTask = task;
  gradleUpdateTask = task;
  gradleFlags = [
    "--stacktrace" "--no-configuration-cache" "--no-build-cache"
    "-Porg.gradle.java.installations.auto-download=false"
    "-Dorg.gradle.java.home=${jdk}"
    "-Pkotlin.js.nodeJsToolchainMode=preinstalled"
    "-Pkotlin.js.nodeJsToolchainPreinstalledExecutable=${nodejs}/bin/node"
  ] ++ lib.optional (!reference) "-Pcg.scope=web";
  postPatch = lib.optionalString reference ''
    python3 ${./wasm-reference/web-only.py}
  '' + ''
    cat ${./wasm-tools.gradle.kts} >> build.gradle.kts
  '' + ''
    printf '\n%s\n' 'kotlin.js.yarn=false' >> gradle.properties
  '' + ''
    mkdir -p kotlin-js-store/wasm
    cp ${npmLock} kotlin-js-store/wasm/package-lock.json
    chmod u+w kotlin-js-store/wasm/package-lock.json
  '';
  preBuild = ''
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
    test -s ${dist}/index.html
    test -s ${dist}/${module}.mjs
    test -s ${dist}/importmap-loader.js
    find ${dist} -type f -name '*.wasm' -print -quit | grep -q .
    mkdir -p "$out"
    cp -r ${dist}/. "$out/"
    runHook postInstall
  '';
})
