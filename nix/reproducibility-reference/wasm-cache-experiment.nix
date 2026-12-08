# Temporary COM-60 compatibility probe. Production packages are not modified.
# Use the pinned native fetchNpmDeps cache directly, as npmConfigHook does for
# fetcherVersion=1. Retain Kotlin's generated workspace and npm install task.
{ lib, fetchNpmDeps, package, lockDir }:
let
  cache = fetchNpmDeps {
    src = lockDir;
    hash = lib.removeSuffix "\n" (builtins.readFile (lockDir + "/cache.hash"));
    fetcherVersion = 1;
  };
  original = ''
    export npm_config_cache="$(mktemp -d)"
    cp -r ${cache}/. "$npm_config_cache/"
    chmod -R u+w "$npm_config_cache"
  '';
  replacement = ''
    export npm_config_cache="${cache}"
    test -r "$npm_config_cache/package-lock.json"
    test ! -w "$npm_config_cache"
    echo "Using native read-only npm cache: $npm_config_cache"
  '';
in package.overrideAttrs (old: {
  preBuild = assert lib.hasInfix original old.preBuild;
    builtins.replaceStrings [ original ] [ replacement ] old.preBuild;
})
