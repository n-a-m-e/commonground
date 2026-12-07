{
  description = "CommonGround reproducible build foundation";

  # Pin the inspected upstream Nixpkgs Gradle packaging implementation.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/300bae71132bafa9129482de1f63f66e7dd22543";

  inputs.wasm-template = {
    url = "github:Kotlin/kotlin-wasm-compose-template/15114d6b913b0d7f27a34959691eee00951ad7a0";
    flake = false;
  };

  # Source only: Sphinx-Needs is not yet packaged in Nixpkgs.
  # This upstream revision supports Nixpkgs' jsonschema-rs 0.63.2.
  inputs.sphinx-needs-src = {
    url = "github:useblocks/sphinx-needs/997455ebddbf07674c74b04c8e29fb6b400f1efc";
    flake = false;
  };

  outputs = { self, nixpkgs, wasm-template, sphinx-needs-src }: let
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
    # Only the files used by a component affect its Nix store path.
    catalogueFiles = pkgs.lib.fileset.unions [
      ./catalogue
      ./catalogue-tools/check_source.py
      ./catalogue-tools/validate.py
    ];
    catalogueSource = pkgs.lib.fileset.toSource {
      root = ./.;
      fileset = catalogueFiles;
    };
    webSource = pkgs.lib.fileset.toSource {
      root = ./.;
      fileset = pkgs.lib.fileset.unions [
        catalogueFiles
        ./catalogue-tools/build_snapshot.py
        ./catalogue-tools/generate_compose.py
        ./src
        ./gradle
        ./build.gradle.kts
        ./settings.gradle.kts
        ./gradle.properties
      ];
    };
    # Stable content-based catalogue identity, not a global Git commit.
    catalogueRevision = builtins.baseNameOf (toString catalogueSource);
    composeCatalogue = pkgs.callPackage ./nix/compose-catalogue/package.nix {
      inherit gradle;
      nodejs = pkgs.nodejs_24;
      yarn = pkgs.yarn.override { nodejs = pkgs.nodejs_24; };
      src = webSource;
      sourceRevision = catalogueRevision;
    };
    sourceRevision = if self ? rev then self.rev else self.dirtyRev or "local build";
    documentation = import ./nix/documentation.nix {
      inherit pkgs;
      sourceRevision = catalogueRevision;
      source = catalogueSource;
      sphinxNeedsSource = sphinx-needs-src.outPath;
    };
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
      # Stamp the actual checkout revision only during cheap site assembly.
      # Preserve the content identity embedded in the cached Compose snapshot.
      chmod u+w "$out/features/catalogue.json" "$out/features/build-info.txt"
      python -c 'import json,os,sys,pathlib; p=pathlib.Path(sys.argv[1]); d=json.loads(p.read_text()); assert d["schema_version"] == 1; assert d["source_revision"] == sys.argv[2]; d["catalogue_revision"]=d["source_revision"]; d["source_revision"]=os.environ["sourceRevision"]; p.write_text(json.dumps(d,ensure_ascii=False,indent=2)+"\n")' "$out/features/catalogue.json" "${catalogueRevision}"
      printf 'Source commit: %s\nCatalogue input: %s\n' "$sourceRevision" "${catalogueRevision}" > "$out/features/build-info.txt"
      cp "$out/features/build-info.txt" "$out/build-info.txt"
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
        (pkgs.yarn.override { nodejs = pkgs.nodejs_24; }) pkgs.binaryen pkgs.git pkgs.cacert ];
      WASM_TEMPLATE_SRC = wasm-template.outPath;
      YARN_LOCK_PARSER = "${pkgs.prefetch-yarn-deps}/libexec/yarnpkg-lockfile.js";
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
