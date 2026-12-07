# Pkl Gradle packaging + AndroidX offline Yarn tasks + Logseq separate caches.
{ stdenvNoCC, gradle, jdk17, python312, src, lib, fetchYarnDeps,
  runCommand, nodejs, prefetch-yarn-deps }:
let
  locks = ./locks;
  readHash = kind: lib.removeSuffix "\n" (builtins.readFile (locks + "/${kind}.hash"));
  cache = kind: fetchYarnDeps {
    name = "wasm-reference-${kind}-yarn";
    yarnLock = locks + "/${kind}.yarn.lock";
    sha256 = readHash kind;
  };
  ready = builtins.pathExists (locks + "/workspace.yarn.lock")
    && builtins.pathExists (locks + "/tooling.yarn.lock")
    && builtins.pathExists (locks + "/workspace.hash")
    && builtins.pathExists (locks + "/tooling.hash");
  mirror = runCommand "wasm-reference-yarn-offline-mirror" { nativeBuildInputs = [ nodejs ]; } ''
    node ${./mirror.js} ${prefetch-yarn-deps}/libexec "$out" ${cache "workspace"} ${cache "tooling"}
  '';
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "commonground-wasm-reference";
  version = "2026-12-04";
  inherit src;
  nativeBuildInputs = [ gradle jdk17 python312 ];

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
    "--no-configuration-cache"
    "--no-build-cache"
    "-Porg.gradle.java.installations.auto-download=false"
    "-Dorg.gradle.java.home=${jdk17}"
  ];

  preBuild = (builtins.readFile ../wasm-proxy.sh) + (if ready then ''
    export CG_OFFLINE_MIRROR="${mirror}"
    export CG_TOOLING_LOCK="${locks + "/tooling.yarn.lock"}"
    export YARN_YARN_OFFLINE_MIRROR="$CG_OFFLINE_MIRROR"
    export YARN_YARN_OFFLINE_MIRROR_PRUNING=false
    export YARN_CACHE_FOLDER="$(mktemp -d)"
    echo "Using hash-verified offline Yarn mirror: $CG_OFFLINE_MIRROR"
  '' else ''
    echo "Missing candidate Yarn locks/hashes; run bootstrap-locks.sh first" >&2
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
    mkdir -p "$out"
    cp -r webApp/build/dist/wasmJs/productionExecutable/. "$out/"
    runHook postInstall
  '';
})
