{ callPackage, src }:
callPackage ../wasm-build.nix {
  inherit src;
  depsFile = ./deps.json;
  lockDir = ./locks;
  reference = true;
}
