# Pkl Gradle packaging + AndroidX offline tasks + Logseq separate ecosystems
# + Hermeto native Yarn mirror. Candidate mirror is a hash-pinned CI input.
{ stdenvNoCC, gradle, jdk17, python312, src, lib, nodejs, yarn }:
let
  locks = ./locks;
  ready = builtins.pathExists (locks + "/workspace.yarn.lock")
    && builtins.pathExists (locks + "/native-mirror.hash")
    && builtins.pathExists (locks + "/native-mirror");
  mirror = builtins.path {
    path = locks + "/native-mirror";
    name = "wasm-reference-native-yarn-mirror";
    sha256 = lib.removeSuffix "\n" (builtins.readFile (locks + "/native-mirror.hash"));
  };
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "commonground-wasm-reference";
  version = "2026-12-04";
  inherit src;
  nativeBuildInputs = [ gradle jdk17 python312 nodejs yarn ];

  postPatch = ''
    python3 ${./web-only.py}
    cat ${./offline.gradle.kts} >> build.gradle.kts
  '' + lib.optionalString ready ''
    mkdir -p kotlin-js-store/wasm
    cp ${locks + "/workspace.yarn.lock"} kotlin-js-store/wasm/yarn.lock
    chmod u+w kotlin-js-store/wasm/yarn.lock
  '';

  mitmCache = gradle.fetchDeps {
    pkg = finalAttrs.finalPackage;
    data = ./deps.json;
  };

  gradleBuildTask = ":webApp:wasmJsBrowserDistribution";
  gradleUpdateTask = finalAttrs.gradleBuildTask;
  gradleFlags = [
    "--stacktrace"
    "--no-configuration-cache"
    "--no-build-cache"
    "-Porg.gradle.java.installations.auto-download=false"
    "-Dorg.gradle.java.home=${jdk17}"
  ];

  preBuild = (builtins.readFile ../wasm-proxy.sh) + (if ready then ''
    export CG_NODE="${nodejs}/bin/node"
    export CG_YARN="${yarn}/bin/yarn"
    "$CG_NODE" --version
    "$CG_YARN" --version
    export CG_OFFLINE_MIRROR="${mirror}"
    export CG_TOOLING_LOCK="${if builtins.pathExists (locks + "/tooling.yarn.lock") then locks + "/tooling.yarn.lock" else ""}"
    export YARN_YARN_OFFLINE_MIRROR="$CG_OFFLINE_MIRROR"
    export YARN_YARN_OFFLINE_MIRROR_PRUNING=false
    export YARN_CACHE_FOLDER="$(mktemp -d)"
    echo "Using hash-verified offline Yarn mirror: $CG_OFFLINE_MIRROR"
  '' else ''
    echo "Missing native mirror and candidate locks; run reference bootstrap first" >&2
    exit 1
  '') + ''
    if [ "''${IN_GRADLE_UPDATE_DEPS:-0}" != 1 ]; then
      python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert any(not k.startswith("!") for k in d), "Reference dependency lock not recorded"' "${./deps.json}"
    fi
  '';

  installPhase = ''
    runHook preInstall
    cmp kotlin-js-store/wasm/yarn.lock "${if ready then locks + "/workspace.yarn.lock" else ./deps.json}"
    test -f webApp/build/dist/wasmJs/productionExecutable/index.html
    test -f webApp/build/dist/wasmJs/productionExecutable/reference.mjs
    test -f webApp/build/dist/wasmJs/productionExecutable/importmap-loader.js
    mkdir -p "$out"
    cp -r webApp/build/dist/wasmJs/productionExecutable/. "$out/"
    runHook postInstall
  '';
})
