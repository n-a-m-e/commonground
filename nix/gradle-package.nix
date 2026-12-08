# Common native Nixpkgs Gradle packaging; platform-specific tasks and hooks
# stay with each package. No custom dependency resolver.
{ stdenvNoCC, gradle, jdk }:
depsFile: attrs:
stdenvNoCC.mkDerivation (finalAttrs: {
  version = "0.1.0";
  mitmCache = gradle.fetchDeps {
    pkg = finalAttrs.finalPackage;
    data = depsFile;
  };
  nativeBuildInputs = [ gradle jdk ];
} // attrs finalAttrs)
