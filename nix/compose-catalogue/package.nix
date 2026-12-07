# Packaging pattern: Nixpkgs' Pkl recipe (MIT-licensed Nixpkgs).
# https://github.com/NixOS/nixpkgs/blob/300bae71132bafa9129482de1f63f66e7dd22543/pkgs/by-name/pk/pkl/package.nix
# No Pkl source or Pkl-specific test exclusions.
{
  stdenvNoCC,
  gradle,
  jdk17,
  python312,
  src,
  sourceRevision,
  nodejs,
  yarn,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "commonground-compose-catalogue";
  version = "0.1.0";
  inherit src;

  nativeBuildInputs = [ gradle jdk17 python312 nodejs yarn ];

  mitmCache = gradle.fetchDeps {
    pkg = finalAttrs.finalPackage;
    data = ./deps.json;
  };

  # Record the real export tasks, including lazily resolved dependencies.
  gradleBuildTask = "generateCatalogue wasmJsBrowserDistribution";
  gradleUpdateTask = finalAttrs.gradleBuildTask;

  gradleFlags = [
    "-Porg.gradle.java.installations.auto-download=false"
    "-Dorg.gradle.java.home=${jdk17}"
  ];

  env.GITHUB_SHA = sourceRevision;
  env.PYTHON = "${python312}/bin/python3";

  # The empty bootstrap manifest is only usable to generate a real lock.
  # No normal artifact may be built from an unpopulated lock.
  preBuild = (builtins.readFile ../wasm-proxy.sh) + ''
    if [ "${"$"}{IN_GRADLE_UPDATE_DEPS:-0}" != 1 ]; then
      python3 -c 'import json; d=json.load(open("nix/compose-catalogue/deps.json")); assert any(not k.startswith("!") for k in d), "Dependency lock not recorded"'
    fi
  '';

  installPhase = ''
    runHook preInstall
    test -f build/dist/wasmJs/productionExecutable/index.html
    test -f build/generated/catalogue/catalogue.json
    mkdir -p "$out/gallery" "$out/data"
    cp -r build/dist/wasmJs/productionExecutable/. "$out/gallery/"
    cp build/generated/catalogue/catalogue.json "$out/data/"
    runHook postInstall
  '';
})
