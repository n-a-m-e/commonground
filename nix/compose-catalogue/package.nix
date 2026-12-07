{ callPackage, gradle, src, sourceRevision, nodejs, yarn }:
callPackage ../wasm-build.nix {
  inherit gradle src sourceRevision nodejs yarn;
  depsFile = ./deps.json;
  lockDir = ./locks;
}
