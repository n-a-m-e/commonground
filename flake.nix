{
  description = "CommonGround reproducible build foundation";

  # Pin the inspected upstream Nixpkgs Gradle packaging implementation.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/300bae71132bafa9129482de1f63f66e7dd22543";

  inputs.wasm-template = {
    url = "github:Kotlin/kotlin-wasm-compose-template/15114d6b913b0d7f27a34959691eee00951ad7a0";
    flake = false;
  };

  outputs = { self, nixpkgs, wasm-template }: let
    system = "x86_64-linux";
    pkgs = import nixpkgs { inherit system; };
    # Match the successful Pages build, not the latest Gradle major package.
    gradle = (pkgs.gradle-packages.mkGradle {
      version = "9.5.0";
      # https://gradle.org/release-checksums/
      hash = "sha256:553c78f50dafcd54d65b9a444649057857469edf836431389695608536d6b746";
      defaultJava = pkgs.jdk17;
    }).wrapped;
    # Match the upstream template's checked-in wrapper and checksum.
    templateGradle = (pkgs.gradle-packages.mkGradle {
      version = "9.8.1";
      hash = "sha256:dce76f55f8e251a3a1f130eb120f30b3d271de2b76c9b0729d316b5a1b6dc01f";
      defaultJava = pkgs.jdk17;
    }).wrapped;
    wasmReference = pkgs.callPackage ./nix/wasm-reference/package.nix {
      gradle = templateGradle;
      nodejs = pkgs.nodejs_24;
      yarn = pkgs.yarn.override { nodejs = pkgs.nodejs_24; };
      src = wasm-template.outPath;
    };
    composeCatalogue = pkgs.callPackage ./nix/compose-catalogue/package.nix {
      inherit gradle;
      nodejs = pkgs.nodejs_24;
      yarn = pkgs.yarn.override { nodejs = pkgs.nodejs_24; };
      src = self.outPath;
      sourceRevision = self.rev or "local build";
    };
  in {
    packages.${system} = {
      compose-catalogue = composeCatalogue;
      wasm-reference = wasmReference;
      wasm-reference-deps-update = wasmReference.mitmCache.updateScript;
      gradle-deps-update = composeCatalogue.mitmCache.updateScript;
    };
    devShells.${system} = {
      wasm-reference-bootstrap = pkgs.mkShell {
        packages = [ templateGradle pkgs.jdk17 pkgs.python312 pkgs.nodejs_24 (pkgs.yarn.override { nodejs = pkgs.nodejs_24; }) pkgs.git pkgs.cacert ];
        WASM_TEMPLATE_SRC = wasm-template.outPath;
      };
      default = pkgs.mkShell {
        packages = [ gradle pkgs.jdk17 pkgs.python312 pkgs.nodejs_24 (pkgs.yarn.override { nodejs = pkgs.nodejs_24; }) ];
      };
    };
  };
}
