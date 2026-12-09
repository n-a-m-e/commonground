# Native Nixpkgs Python packages; local recipes only for missing packages.
{ pkgs, source, sourceRevision, sphinxNeedsSource }:
let
  python = pkgs.python312;
  ps = python.pkgs;
  # These three libraries share the same pinned upstream source tree.
  needsPackage = pname: version: dependencies: ps.buildPythonPackage {
    inherit pname version dependencies;
    src = sphinxNeedsSource + "/packages/" + pname;
    pyproject = true;
    # Upstream layout.py generates random UUID4 wrapper IDs. The catalogue
    # renders one canonical record per source document; use its stable need ID.
    postPatch = pkgs.lib.optionalString (pname == "sphinx-needs") ''
      substituteInPlace src/sphinx_needs/layout.py \
        --replace-fail 'container_id = "SNCB-" + str(uuid.uuid4())[:8]' 'container_id = "SNCB-" + str(data["id"])'
    '';
    build-system = [ ps.flit-core ];
    # The full upstream suite is outside these subdirectories. The actual
    # documentation build below is the downstream integration test.
    doCheck = false;
    pythonImportsCheck = [ (builtins.replaceStrings [ "-" ] [ "_" ] pname) ];
  };
  ubProject = needsPackage "ub-project" "1.3.0" [ ps.tomli ];
  ubNeedsExchange = needsPackage "ub-needs-exchange" "1.2.0" [];
  sphinxDataViewer = ps.buildPythonPackage {
    pname = "sphinx-data-viewer";
    version = "0.1.5";
    format = "wheel";
    src = pkgs.fetchurl {
      url = "https://files.pythonhosted.org/packages/57/60/5e902d53a5eb3ec7166a8eda602bd78d4b8671a73917567edc8f13a3b366/sphinx_data_viewer-0.1.5-py3-none-any.whl";
      hash = "sha256:b74b1d304c505c464d07c7b225ed0d84ea02dcc88bc1c49cdad7c2275fbbdad4";
    };
    dependencies = [ ps.sphinx ];
    pythonImportsCheck = [ "sphinx_data_viewer" ];
  };
  # No Python bindings for MiniJinja in the pinned package set.
  # This is the upstream lock's ABI3 x86_64 wheel, installed by Nixpkgs.
  minijinja = ps.buildPythonPackage {
    pname = "minijinja";
    version = "3.1.0";
    format = "wheel";
    src = pkgs.fetchurl {
      url = "https://files.pythonhosted.org/packages/c9/c9/f30ec5c2279c1ee0a3df5e329cdfdaeb5d910a406117814ee0fa6554498a/minijinja-3.1.0-cp310-abi3-manylinux2014_x86_64.manylinux_2_17_x86_64.whl";
      hash = "sha256:e22c72ef757b576b8ab5d1d690acd0c5c33d3b8a646ce338f44b2fa802cac87f";
    };
    nativeBuildInputs = [ pkgs.autoPatchelfHook ];
    buildInputs = [ pkgs.stdenv.cc.cc.lib ];
    pythonImportsCheck = [ "minijinja" ];
  };
  sphinxNeeds = needsPackage "sphinx-needs" "9.3.0" [
    ps.sphinx ps.docutils ps.requests-file ps.requests ps.jsonschema-rs
    ps.sphinxcontrib-jquery ps.typing-extensions
    sphinxDataViewer minijinja ubProject ubNeedsExchange
  ];
  pythonEnv = python.withPackages (p: [ p.sphinx p.myst-parser sphinxNeeds ]);
in {
  schemaCheck = pkgs.runCommand "commonground-schema-check" {
    nativeBuildInputs = [ pythonEnv ];
    SOURCE_DATE_EPOCH = "1";
  } ''
    export HOME="$TMPDIR"
    mkdir -p "$TMPDIR/schema"
    cp ${../catalogue/ubproject.toml} "$TMPDIR/schema/ubproject.toml"
    cp ${../catalogue/schemas.json} "$TMPDIR/schema/schemas.json"
    python ${../catalogue-tools/test_schema.py} "$TMPDIR/schema"
    touch "$out"
  '';
  documentation = pkgs.runCommand "commonground-documentation" {
  nativeBuildInputs = [ pythonEnv ];
  GITHUB_SHA = sourceRevision;
  SOURCE_DATE_EPOCH = "1";
} ''
  export HOME="$TMPDIR"
  cd ${source}
  python -m sphinx -b html -W --keep-going -d "$TMPDIR/doctrees" catalogue "$out"
  python catalogue-tools/check_structure.py catalogue "$out/needs.json"
  # The native report contains wall-clock throughput, not documentation content.
  # Preserve its original diagnostics in the build log; require zero violations
  # before excluding this non-distributable runtime measurement from the site.
  cat "$out/schema_violations.json"
  python -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["validated_needs_count"] > 0 and not d["validation_warnings"], d' "$out/schema_violations.json"
  rm "$out/schema_violations.json"
  test -f "$out/index.html"
  test -f "$out/overview.html"
  printf 'Source commit: %s\n' "$GITHUB_SHA" > "$out/build-info.txt"
'';
}
