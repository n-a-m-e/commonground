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
    inherit (pkgs) gradle nodejs binaryen jdk;
    wasmReference = pkgs.callPackage ./nix/wasm-build.nix {
      src = wasm-template.outPath;
      lockDir = ./nix/wasm-reference;
      reference = true;
    };
    # Experimental JVM conformance; not a production check until locks are reviewed.
    split = pkgs.callPackage ./nix/reproducibility-reference/split-reference.nix {
      src = ./nix/reproducibility-reference/split-project;
    };
    # Only the files used by a component affect its Nix store path.
    catalogueFiles = pkgs.lib.fileset.unions [
      ./catalogue
      ./catalogue-tools/check_structure.py
    ];
    catalogueSource = pkgs.lib.fileset.toSource {
      root = ./.;
      fileset = catalogueFiles;
    };
    webFiles = pkgs.lib.fileset.unions [
      ./core
      ./shared
      ./webApp
      ./sqlProbe
      ./gradle
      ./build.gradle.kts
      ./settings.gradle.kts
      ./gradle.properties
    ];
    webSource = pkgs.lib.fileset.toSource {
      root = ./.;
      fileset = webFiles;
    };
    # Keep Gradle project definitions and npm workspace discovery unchanged.
    # A pure core-test edit must not invalidate the deployable web compilation.
    webApplicationSource = pkgs.lib.fileset.toSource {
      root = ./.;
      fileset = pkgs.lib.fileset.difference webFiles ./core/src/commonTest;
    };
    # Stable content-based catalogue identity, not a global Git commit.
    catalogueRevision = builtins.baseNameOf (toString catalogueSource);
    # Native updateScript must still see every test and recording task.
    recordingPackage = pkgs.callPackage ./nix/wasm-build.nix {
      src = webSource;
      lockDir = ./nix/compose-catalogue;
    };
    composeCatalogue = recordingPackage.override {
      src = webApplicationSource;
      dependencyCache = recordingPackage.mitmCache;
    };
    webConformance = recordingPackage.override {
      conformance = true;
      dependencyCache = recordingPackage.mitmCache;
    };
    sourceRevision = if self ? rev then self.rev else self.dirtyRev or "local build";
    docs = import ./nix/documentation.nix {
      inherit pkgs;
      sourceRevision = catalogueRevision;
      source = catalogueSource;
      sphinxNeedsSource = sphinx-needs-src.outPath;
    };
    inherit (docs) documentation;
    structureCheck = pkgs.runCommand "commonground-structure-check" {
      nativeBuildInputs = [ pkgs.python312 ];
    } ''
      mkdir -p "$TMPDIR/tests"
      cp ${./catalogue-tools/check_structure.py} "$TMPDIR/tests/check_structure.py"
      cp ${./catalogue-tools/test_structure.py} "$TMPDIR/tests/test_structure.py"
      python "$TMPDIR/tests/test_structure.py"
      touch "$out"
    '';
    # Sphinx is the canonical parser; publish only the public field allowlist.
    catalogueJson = pkgs.runCommand "commonground-catalogue-json" {
      nativeBuildInputs = [ pkgs.python312 ];
      GITHUB_SHA = catalogueRevision;
    } ''
      mkdir -p "$out"
      python ${./catalogue-tools/generate_catalogue.py} ${documentation}/needs.json "$out/catalogue.json"
    '';
    lockCheck = pkgs.runCommand "commonground-lock-check" {
      nativeBuildInputs = [ pkgs.python312 ];
    } ''
      python ${./nix/check-locks.py} ${./nix/wasm-reference/deps.json} ${./nix/compose-catalogue/deps.json} ${./nix/reproducibility-reference/deps.json} \
        --npm-dir ${./nix/wasm-reference/npm} --npm-dir ${./nix/compose-catalogue/npm}
      # Regression: native recorder splits the host and the download path.
      printf '%s\n' '{"!version":1,"https://nodejs.org":{"dist/v24/node":{"tar.gz":"test"}}}' > "$TMPDIR/forbidden.json"
      if python ${./nix/check-locks.py} "$TMPDIR/forbidden.json" > "$TMPDIR/rejected.log" 2>&1; then
        echo "Unexpected Node.js download accepted" >&2
        exit 1
      fi
      grep -F 'unexpected dependency repository: https://nodejs.org' "$TMPDIR/rejected.log"
      touch "$out"
    '';
    site = pkgs.runCommand "commonground-pages" { nativeBuildInputs = [ pkgs.python312 ]; inherit sourceRevision; } ''
      mkdir -p "$out"
      cp -r ${composeCatalogue}/. "$out/"
      test ! -e "$out/sql-probe"
      test ! -e "$out/sqlprobe.mjs"
      test ! -e "$out/features"
      mkdir "$out/features"
      cp -r ${documentation}/. "$out/features/"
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
    updateLocks = pkgs.writeShellApplication {
      name = "update-locks";
      runtimeInputs = [ pkgs.nix pkgs.git pkgs.coreutils pkgs.diffutils pkgs.gnugrep
        gradle jdk nodejs binaryen pkgs.python312 pkgs.prefetch-npm-deps ];
      text = ''
        export CG_WEB_SRC="${webSource}"
        export WASM_TEMPLATE_SRC="${wasm-template.outPath}"
        export CG_WASM_CONFIG="${pkgs.callPackage ./nix/wasm-config.nix {}}"
        export CG_NPM_UPDATER="${./nix/update-npm-lock.sh}"
        export CG_LOCK_CHECK="${./nix/check-locks.py}"
        export NIX_SSL_CERT_FILE="''${NIX_SSL_CERT_FILE:-${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt}"
        exec bash ${./nix/update-locks.sh} "$@"
      '';
    };
    verifyBuild = pkgs.writeShellApplication {
      name = "verify-build";
      runtimeInputs = [ pkgs.nix pkgs.git pkgs.coreutils pkgs.findutils pkgs.gnugrep pkgs.gnutar pkgs.python312 ];
      text = ''
        cd "$(git rev-parse --show-toplevel)"
        exec bash nix/verify-build.sh "$@"
      '';
    };
    updateShell = pkgs.mkShell {
      inputsFrom = [ composeCatalogue ];
      packages = [ pkgs.git pkgs.cacert ];
      WASM_TEMPLATE_SRC = wasm-template.outPath;
    };
  in {
    packages.${system} = {
      default = site;
      inherit site documentation split;
      update-split-deps = split.mitmCache.updateScript;
      catalogue-json = catalogueJson;
      web = composeCatalogue;
      browser-smoke = browserSmoke;
      review-dates = reviewDates;
      update-locks = updateLocks;
      verify-build = verifyBuild;
      web-conformance = webConformance;
      wasm-reference = wasmReference;
      wasm-reference-deps-update = wasmReference.mitmCache.updateScript;
      gradle-deps-update = composeCatalogue.mitmCache.updateScript;
    };
    devShells.${system} = {
      default = updateShell;
    };
    checks.${system} = {
      catalogue = catalogueJson;
      documentation = documentation;
      web = composeCatalogue;
      web-conformance = webConformance;
      dependency-locks = lockCheck;
      schema = docs.schemaCheck;
      structure = structureCheck;
      wasm-reference = wasmReference;
      site = site;
    };
    apps.${system} = {
      review-dates = {
        type = "app";
        program = "${reviewDates}/bin/commonground-review-dates";
      };
      browser-smoke = {
        type = "app";
        program = "${browserSmoke}/bin/commonground-browser-smoke";
      };
    };
  };
}
