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
    # Use the pinned Nixpkgs defaults: Gradle 8.14.8, JDK 21, Node 24.
    inherit (pkgs) gradle nodejs yarn binaryen jdk;
    wasmReference = pkgs.callPackage ./nix/wasm-reference/package.nix {
      src = wasm-template.outPath;
    };
    wasmReferenceNpm = pkgs.callPackage ./nix/wasm-build.nix {
      src = wasm-template.outPath;
      reference = true;
      depsFile = ./nix/wasm-reference/deps.json;
      lockDir = ./nix/wasm-reference/npm;
      npmLock = ./nix/wasm-reference/npm/package-lock.json;
      npmCache = pkgs.callPackage ./nix/npm-cache.nix {
        lock = ./nix/wasm-reference/npm/package-lock.json;
      };
    };
    nativeNpmLock = ./nix/wasm-reference/npm/package-lock.json;
    nativeNpmHashFile = ./nix/wasm-reference/npm/cache.hash;
    nativeNpmSource = pkgs.runCommand "reference-npm-lock" {} ''
      mkdir "$out"
      cp ${nativeNpmLock} "$out/package-lock.json"
    '';
    nativeNpmReference = pkgs.callPackage ./nix/wasm-build.nix {
      src = wasm-template.outPath;
      reference = true;
      depsFile = ./nix/wasm-reference/deps.json;
      lockDir = ./nix/wasm-reference/npm;
      npmLock = nativeNpmLock;
      npmCache = pkgs.fetchNpmDeps {
        src = nativeNpmSource;
        hash = pkgs.lib.removeSuffix "\n" (builtins.readFile nativeNpmHashFile);
        fetcherVersion = 1;
      };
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
    # Sphinx is the canonical parser; publish only the public field allowlist.
    catalogueJson = pkgs.runCommand "commonground-catalogue-json" {
      nativeBuildInputs = [ pkgs.python312 ];
      GITHUB_SHA = catalogueRevision;
    } ''
      mkdir -p "$out"
      python ${./catalogue-tools/generate_compose.py} ${documentation}/needs.json "$out/catalogue.json"
    '';
    lockCheck = pkgs.runCommand "commonground-lock-check" {
      nativeBuildInputs = [ pkgs.python312 nodejs ];
    } ''
      for dir in ${./nix/wasm-reference/locks} ${./nix/compose-catalogue/locks}; do
        node ${./nix/yarn-lock-to-json.cjs} ${pkgs.prefetch-yarn-deps}/libexec/yarnpkg-lockfile.js "$dir/yarn.lock" | cmp - "$dir/yarn.json"
      done
      python -c 'import json,sys; [(_ for _ in ()).throw(ValueError(p)) for p in sys.argv[1:] if not any(not k.startswith("!") for k in json.load(open(p)))]' ${./nix/wasm-reference/deps.json} ${./nix/compose-catalogue/deps.json}
      touch "$out"
    '';
    site = pkgs.runCommand "commonground-pages" { nativeBuildInputs = [ pkgs.python312 ]; inherit sourceRevision; } ''
      mkdir -p "$out"
      cp -r ${composeCatalogue}/gallery/. "$out/"
      test ! -e "$out/features"
      mkdir "$out/features"
      cp -r ${documentation}/. "$out/features/"
      cmp ${composeCatalogue}/data/catalogue.json ${catalogueJson}/catalogue.json
      cp ${catalogueJson}/catalogue.json "$out/features/"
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
    reviewDates = pkgs.writeShellApplication {
      name = "commonground-review-dates";
      runtimeInputs = [ pkgs.python312 ];
      text = ''
        python ${./catalogue-tools/review_dates.py} "${documentation}/needs.json" "$@"
      '';
    };
    updateShell = pkgs.mkShell {
      packages = [ gradle jdk pkgs.python312 nodejs yarn binaryen pkgs.git pkgs.cacert ];
      WASM_TEMPLATE_SRC = wasm-template.outPath;
      YARN_LOCK_PARSER = "${pkgs.prefetch-yarn-deps}/libexec/yarnpkg-lockfile.js";
    };
  in {
    packages.${system} = {
      default = site;
      inherit site documentation;
      catalogue-json = catalogueJson;
      web = composeCatalogue;
      browser-smoke = browserSmoke;
      review-dates = reviewDates;
      inherit (pkgs) prefetch-npm-deps;
      compose-catalogue = composeCatalogue;
      wasm-reference = wasmReference;
      wasm-reference-npm = wasmReferenceNpm;
      wasm-reference-deps-update = wasmReference.mitmCache.updateScript;
      gradle-deps-update = composeCatalogue.mitmCache.updateScript;
    } // pkgs.lib.optionalAttrs (builtins.pathExists nativeNpmHashFile) {
      wasm-reference-native-npm = nativeNpmReference;
    };
    devShells.${system} = {
      default = updateShell;
      npm-experiment = pkgs.mkShell {
        packages = [ gradle jdk pkgs.python312 nodejs binaryen pkgs.git pkgs.cacert ];
        WASM_TEMPLATE_SRC = wasm-template.outPath;
      };
    };
    checks.${system} = {
      catalogue = catalogueJson;
      documentation = documentation;
      web = composeCatalogue;
      dependency-locks = lockCheck;
      wasm-reference = wasmReference;
      site = site;
    };
    apps.${system}.review-dates = {
      type = "app";
      program = "${reviewDates}/bin/commonground-review-dates";
    };
    apps.${system}.browser-smoke = {
      type = "app";
      program = "${browserSmoke}/bin/commonground-browser-smoke";
    };
  };
}
