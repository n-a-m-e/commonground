{ callPackage, src, sourceRevision }:
callPackage ../wasm-build.nix {
  inherit src sourceRevision;
  depsFile = ./deps.json;
  lockDir = ./locks;
}
