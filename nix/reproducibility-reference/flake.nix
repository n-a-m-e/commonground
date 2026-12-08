{
  description = "COM-60 isolated native Nixpkgs Gradle comparison";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/300bae71132bafa9129482de1f63f66e7dd22543";
  inputs.fixture-source = {
    url = "github:nix-purifiers/gradle-purifier/7218ea9ffdf675f3bd331986421fbafae29b54ef";
    flake = false;
  };
  outputs = { self, nixpkgs, fixture-source }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      # Match the upstream reference's Gradle version rather than introducing
      # a Gradle upgrade as another variable. Use only the Nixpkgs builder.
      gradle = (pkgs.gradle-packages.mkGradle {
        version = "9.1.0";
        hash = "sha256-oX3dhaJran9d23H/iwX8UQTAICxuZHgkKXkMkzaGyAY=";
        defaultJava = pkgs.jdk21;
      }).wrapped;
      reference = pkgs.callPackage ./package.nix {
        inherit gradle;
        src = fixture-source.outPath + "/tests/fixtures/kotlin-app";
      };
      ktor = import ./ktor-reference.nix { inherit reference; };
      compose = pkgs.callPackage ./compose-reference.nix { inherit ktor; };
      split = pkgs.callPackage ./split-reference.nix {
        # Match production's pinned Nixpkgs default; no separate Gradle pin.
        inherit (pkgs) gradle;
        src = ./split-project;
      };
    in {
      packages.${system} = {
        default = split;
        inherit reference ktor compose split;
        update-deps = reference.mitmCache.updateScript;
        update-ktor-deps = ktor.mitmCache.updateScript;
        update-compose-deps = compose.mitmCache.updateScript;
        update-split-deps = split.mitmCache.updateScript;
      };
      checks.${system} = { inherit reference ktor compose split; };
    };
}
