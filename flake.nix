{
  description = "CommonGround reproducible build foundation";

  # Pin the inspected upstream Nixpkgs Gradle packaging implementation.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/300bae71132bafa9129482de1f63f66e7dd22543";

  inputs.wasm-template = {
    url = "github:Kotlin/kotlin-wasm-compose-template/15114d6b913b0d7f27a34959691eee00951ad7a0";
    flake = false;
  };

  inputs.pyproject-nix = {
    url = "github:pyproject-nix/pyproject.nix/d43f0e74444c1f266c640fc49ce6ce6fb69d33c3";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  inputs.uv2nix = {
    url = "github:pyproject-nix/uv2nix/c361746c7d630d98b972378290547c8d35542a7a";
    inputs.pyproject-nix.follows = "pyproject-nix";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  inputs.pyproject-build-systems = {
    url = "github:pyproject-nix/build-system-pkgs/bdbc5f8dd2ad6136bb2ccecb14f6ec343965b194";
    inputs.pyproject-nix.follows = "pyproject-nix";
    inputs.uv2nix.follows = "uv2nix";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { self, nixpkgs, wasm-template, pyproject-nix, uv2nix, pyproject-build-systems }: let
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
      inherit sourceRevision;
    };
    sourceRevision = if self ? rev then self.rev else self.dirtyRev or "local build";
    documentation = if builtins.pathExists ./catalogue/uv.lock then import ./nix/documentation.nix {
      inherit pkgs sourceRevision pyproject-nix uv2nix pyproject-build-systems;
      source = self.outPath;
    } else throw "Missing catalogue/uv.lock; generate and review the Python lock first.";
    site = pkgs.runCommand "commonground-pages" { nativeBuildInputs = [ pkgs.python312 ]; inherit sourceRevision; } ''
      mkdir -p "$out"
      cp -r ${composeCatalogue}/gallery/. "$out/"
      test ! -e "$out/features"
      mkdir "$out/features"
      cp -r ${documentation}/. "$out/features/"
      cp ${composeCatalogue}/data/catalogue.json "$out/features/"
      test -f "$out/index.html"
      test -f "$out/features/index.html"
      test -f "$out/features/needs.json"
      python -c 'import json,os,sys; d=json.load(open(sys.argv[1])); assert d["source_revision"] == os.environ["sourceRevision"]; assert d["schema_version"] == 1' "$out/features/catalogue.json"
      touch "$out/.nojekyll"
    '';
    browserSmoke = pkgs.writeShellApplication {
      name = "commonground-browser-smoke";
      runtimeInputs = [ (pkgs.python312.withPackages (ps: [ ps.playwright ])) ];
      text = ''
        export PLAYWRIGHT_BROWSERS_PATH="${pkgs.playwright-driver.browsers}"
        export PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1
        python ${./catalogue-tools/smoke_browser.py} "$@"
      '';
    };
    updateShell = g: pkgs.mkShell {
      packages = [ g pkgs.jdk17 pkgs.python312 pkgs.nodejs_24
        (pkgs.yarn.override { nodejs = pkgs.nodejs_24; }) pkgs.binaryen pkgs.git pkgs.cacert pkgs.uv ];
      WASM_TEMPLATE_SRC = wasm-template.outPath;
      YARN_LOCK_PARSER = "${pkgs.prefetch-yarn-deps}/libexec/yarnpkg-lockfile.js";
      UV_PYTHON_DOWNLOADS = "never";
      UV_PYTHON = "${pkgs.python312}/bin/python3";
    };
  in {
    packages.${system} = {
      default = site;
      inherit site documentation;
      web = composeCatalogue;
      browser-smoke = browserSmoke;
      compose-catalogue = composeCatalogue;
      wasm-reference = wasmReference;
      wasm-reference-deps-update = wasmReference.mitmCache.updateScript;
      gradle-deps-update = composeCatalogue.mitmCache.updateScript;
    };
    devShells.${system} = {
      reference-lock-update = updateShell templateGradle;
      default = updateShell gradle;
    };
    apps.${system}.browser-smoke = {
      type = "app";
      program = "${browserSmoke}/bin/commonground-browser-smoke";
    };
  };
}
