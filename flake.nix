{
  description = "CommonGround reproducible build foundation";

  # Pin the inspected upstream Nixpkgs Gradle packaging implementation.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/300bae71132bafa9129482de1f63f66e7dd22543";

  outputs = { self, nixpkgs }: let
    system = "x86_64-linux";
    pkgs = import nixpkgs { inherit system; };
    # Match the successful Pages build, not the latest Gradle major package.
    gradle = (pkgs.gradle-packages.mkGradle {
      version = "9.5.0";
      # https://gradle.org/release-checksums/
      hash = "553c78f50dafcd54d65b9a444649057857469edf836431389695608536d6b746";
      defaultJava = pkgs.jdk17;
    }).wrapped;
    composeCatalogue = pkgs.callPackage ./nix/compose-catalogue/package.nix {
      inherit gradle;
      src = self.outPath;
      sourceRevision = self.rev or "local build";
    };
  in {
    packages.${system} = {
      compose-catalogue = composeCatalogue;
      gradle-deps-update = composeCatalogue.mitmCache.updateScript;
    };
    devShells.${system}.default = pkgs.mkShell {
      packages = [ gradle pkgs.jdk17 pkgs.python312 ];
    };
  };
}
