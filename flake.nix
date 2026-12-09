{
  description = "CommonGround reproducible build foundation";

  # Pin the inspected upstream Nixpkgs Gradle packaging implementation.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/300bae71132bafa9129482de1f63f66e7dd22543";

  # Source only: Sphinx-Needs is not yet packaged in Nixpkgs.
  # This upstream revision supports Nixpkgs' jsonschema-rs 0.63.2.
  inputs.sphinx-needs-src = {
    url = "github:useblocks/sphinx-needs/997455ebddbf07674c74b04c8e29fb6b400f1efc";
    flake = false;
  };

  # Independently matched source NAR and native build: run 48211264298.
  inputs.tor-kmp-src = {
    url = "github:AndroidPoet/tor-kmp/991d6c0adef6a61d46f90848088fd748336cdcb4";
    flake = false;
  };

  outputs = { self, nixpkgs, sphinx-needs-src, tor-kmp-src }: let
    system = "x86_64-linux";
    pkgs = import nixpkgs { inherit system; };
    # Use the pinned Nixpkgs defaults: Gradle 8.14.8, JDK 21, Node 24.
    inherit (pkgs) gradle nodejs binaryen jdk;
    backendSource = pkgs.lib.fileset.toSource {
      root = ./.;
      fileset = pkgs.lib.fileset.unions [
        ./server
        ./core
        ./gradle/libs.versions.toml
        ./settings.gradle.kts
        ./build.gradle.kts
        ./gradle.properties
      ];
    };
    backend = pkgs.callPackage ./nix/server/backend-package.nix {
      src = backendSource;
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
    webSource = pkgs.lib.fileset.toSource {
      root = ./.;
      fileset = pkgs.lib.fileset.unions [
        ./core
        ./shared
        ./webApp
        ./gradle
        ./build.gradle.kts
        ./settings.gradle.kts
        ./gradle.properties
      ];
    };
    matrixSource = pkgs.lib.fileset.toSource {
      root = ./.;
      fileset = pkgs.lib.fileset.unions [
        ./tests/integration/matrix ./gradle ./build.gradle.kts
        ./settings.gradle.kts ./gradle.properties
      ];
    };
    # Explicit candidate only. Its lock recording uses a disposable checkout.
    torNative = pkgs.callPackage ./nix/packages/tor.nix {
      src = tor-kmp-src.outPath + "/native";
    };
    matrixCandidate = pkgs.callPackage ./nix/wasm-build.nix {
      src = matrixSource;
      depsFile = ./nix/compose-catalogue/deps.json;
      lockDir = ./nix/compose-catalogue/npm;
      matrix = true;
      inherit torNative;
    };
    # Stable content-based catalogue identity, not a global Git commit.
    catalogueRevision = builtins.baseNameOf (toString catalogueSource);
    recordingPackage = pkgs.callPackage ./nix/wasm-build.nix {
      src = webSource;
      depsFile = ./nix/compose-catalogue/deps.json;
      lockDir = ./nix/compose-catalogue/npm;
    };
    # Disposable full-workspace lock candidate, using the same native recorder.
    # No new approved lock or source format; both distribution closures remain separate.
    workspaceSource = pkgs.lib.fileset.toSource {
      root = ./.;
      fileset = pkgs.lib.fileset.unions [
        ./server ./core ./shared ./webApp ./gradle
        ./build.gradle.kts ./settings.gradle.kts ./gradle.properties
      ];
    };
    workspaceWeb = recordingPackage.override {
      src = workspaceSource;
      workspace = true;
    };
    workspaceConformance = workspaceWeb.override {
      conformance = true;
      dependencyCache = workspaceWeb.mitmCache;
    };
    workspaceBackend = backend.override {
      src = workspaceSource;
      depsFile = ./nix/compose-catalogue/deps.json;
      scope = "all";
      dependencyCache = workspaceWeb.mitmCache;
    };
    # Temporary comparison of the actual web app, using the same package recipe.
    webpackWeb = recordingPackage.override { webpack = true; };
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
      for dir in ${./nix/compose-catalogue/npm}; do
        python -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["lockfileVersion"] == 3; assert all(p.get("integrity","").startswith(("sha512-","sha256-")) and p["resolved"].startswith("https://registry.npmjs.org/") for p in d["packages"].values() if "resolved" in p and not p.get("link",False))' "$dir/package-lock.json"
        grep -Eq '^sha256-[A-Za-z0-9+/]{43}=$' "$dir/cache.hash"
      done
      python -c 'import json,sys; [(_ for _ in ()).throw(ValueError(p)) for p in sys.argv[1:] if not any(not k.startswith("!") for k in json.load(open(p)))]' ${./nix/compose-catalogue/deps.json} ${./nix/server/backend-deps.json}
      touch "$out"
    '';
    site = pkgs.runCommand "commonground-pages" { nativeBuildInputs = [ pkgs.python312 ]; inherit sourceRevision; } ''
      mkdir -p "$out"
      cp -r ${recordingPackage}/. "$out/"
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
        python ${./tests/e2e/browser.py} "$@"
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
        export CG_MATRIX_SRC="${matrixSource}"
        export CG_WORKSPACE_SRC="${workspaceSource}"
        export CG_WEB_SRC="${webSource}"
        export CG_BACKEND_SRC="${backendSource}"
        export CG_WASM_TOOLS="${./tools/build/wasm-tools.gradle.kts}"
        export CG_NPM_UPDATER="${./tools/dependencies/update-npm-lock.sh}"
        export NIX_SSL_CERT_FILE="''${NIX_SSL_CERT_FILE:-${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt}"
        exec bash ${./tools/dependencies/update-locks.sh} "$@"
      '';
    };
    updateShell = pkgs.mkShell {
      inputsFrom = [ backend recordingPackage ];
      packages = [ pkgs.git pkgs.cacert pkgs.prefetch-npm-deps ];
    };
  in {
    packages.${system} = {
      default = site;
      inherit backend;
      tor-native = torNative;
      backend-integration = pkgs.testers.runNixOSTest (import ./tests/integration/backend.nix { inherit backend; });
      backend-deps-update = backend.mitmCache.updateScript;
      # Explicit VM target: separate from static Pages checks.
      server-integration = pkgs.testers.runNixOSTest (import ./tests/integration/integration.nix);
      inherit site documentation;
      catalogue-json = catalogueJson;
      web = recordingPackage;
      web-conformance = webConformance;
      matrix-candidate = matrixCandidate;
      workspace-deps-update = workspaceWeb.mitmCache.updateScript;
      workspace-web = workspaceWeb;
      webpack-web = webpackWeb;
      webpack-deps-update = webpackWeb.mitmCache.updateScript;
      workspace-conformance = workspaceConformance;
      workspace-backend = workspaceBackend;
      matrix-deps-update = matrixCandidate.mitmCache.updateScript;
      browser-smoke = browserSmoke;
      review-dates = reviewDates;
      update-locks = updateLocks;
      inherit (pkgs) prefetch-npm-deps;
      gradle-deps-update = recordingPackage.mitmCache.updateScript;
    };
    nixosModules.server = import ./nix/server/default.nix;
    nixosModules.backend = { ... }: {
      imports = [ ./nix/server/backend-service.nix ];
      commonground.backend.package = backend;
    };
    devShells.${system} = {
      default = updateShell;
    };
    checks.${system} = {
      catalogue = catalogueJson;
      documentation = documentation;
      web = recordingPackage;
      web-conformance = webConformance;
      dependency-locks = lockCheck;
      schema = docs.schemaCheck;
      structure = structureCheck;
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
