{ callPackage, fetchNpmDeps, lib, src }:
callPackage ../wasm-build.nix {
  inherit src;
  reference = true;
  depsFile = ./deps.json;
  lockDir = ./npm;
  npmLock = ./npm/package-lock.json;
  npmCache = fetchNpmDeps {
    src = ./npm;
    hash = lib.removeSuffix "\n" (builtins.readFile ./npm/cache.hash);
    fetcherVersion = 1;
  };
}
