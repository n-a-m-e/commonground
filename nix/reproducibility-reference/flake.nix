{
  description = "COM-60 native Kotlin conformance";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/300bae71132bafa9129482de1f63f66e7dd22543";
  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      split = pkgs.callPackage ./split-reference.nix { src = ./split-project; };
    in {
      packages.${system} = {
        default = split;
        inherit split;
        update-split-deps = split.mitmCache.updateScript;
      };
      checks.${system} = { inherit split; };
    };
}
