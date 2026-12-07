# JetBrains official Kotlin/Wasm Compose template. Upstream source is a flake
# input; only the web-target isolation patch and Nix packaging live here.
{ stdenvNoCC, gradle, jdk17, python312, src }:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "commonground-wasm-reference";
  version = "2026-12-04";
  inherit src;
  nativeBuildInputs = [ gradle jdk17 python312 ];

  postPatch = ''
    python3 ${./web-only.py}
  '';

  mitmCache = gradle.fetchDeps {
    pkg = finalAttrs.finalPackage;
    data = ./deps.json;
  };

  gradleBuildTask = ":webApp:wasmJsBrowserDistribution";
  gradleUpdateTask = finalAttrs.gradleBuildTask;
  gradleFlags = [
    "-Porg.gradle.java.installations.auto-download=false"
    "-Dorg.gradle.java.home=${jdk17}"
  ];

  preBuild = (builtins.readFile ../wasm-proxy.sh) + ''
    if [ "''${IN_GRADLE_UPDATE_DEPS:-0}" != 1 ]; then
      python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert any(not k.startswith("!") for k in d), "Reference dependency lock not recorded"' "${./deps.json}"
    fi
  '';

  installPhase = ''
    runHook preInstall
    test -f webApp/build/dist/wasmJs/productionExecutable/index.html
    mkdir -p "$out"
    cp -r webApp/build/dist/wasmJs/productionExecutable/. "$out/"
    runHook postInstall
  '';
})
