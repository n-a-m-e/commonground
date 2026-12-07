# uv2nix resolves the reviewed uv.lock into a Python environment.
{ pkgs, source, sourceRevision, pyproject-nix, uv2nix, pyproject-build-systems }:
let
  workspace = uv2nix.lib.workspace.loadWorkspace { workspaceRoot = source + "/catalogue"; };
  pythonSet = (pkgs.callPackage pyproject-nix.build.packages {
    python = pkgs.python312;
  }).overrideScope (pkgs.lib.composeManyExtensions [
    pyproject-build-systems.overlays.wheel
    (workspace.mkPyprojectOverlay { sourcePreference = "wheel"; })
  ]);
  pythonEnv = pythonSet.mkVirtualEnv "commonground-docs-env" {
    sphinx = [];
    sphinx-needs = [];
    myst-parser = [];
  };
in pkgs.runCommand "commonground-documentation" {
  nativeBuildInputs = [ pythonEnv ];
  GITHUB_SHA = sourceRevision;
  SOURCE_DATE_EPOCH = "1";
} ''
  export HOME="$TMPDIR"
  cd ${source}
  python catalogue-tools/check_source.py catalogue --source-json "$TMPDIR/source-needs.json"
  python catalogue-tools/validate.py "$TMPDIR/source-needs.json"
  python -m sphinx -b html -W --keep-going -d "$TMPDIR/doctrees" catalogue "$out"
  python catalogue-tools/validate.py "$out/needs.json"
  python catalogue-tools/check_source.py catalogue --export "$out/needs.json"
  test -f "$out/index.html"
  test -f "$out/overview.html"
  printf 'Source commit: %s\n' "$GITHUB_SHA" > "$out/build-info.txt"
''
