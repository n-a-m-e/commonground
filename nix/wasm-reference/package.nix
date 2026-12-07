{ callPackage, gradle, src, nodejs, yarn }:
callPackage ../wasm-build.nix {
  inherit gradle src nodejs yarn;
  depsFile = ./deps.json;
  lockDir = ./locks;
  reference = true;
}
