# Use the original npm v3 lockfile as the only JS dependency manifest.
# Local Gradle workspaces are not fetched. Reject non-registry dependencies.
{ lib, fetchurl, runCommand, nodejs, lock }:
let
  data = lib.importJSON lock;
  packages = builtins.attrValues data.packages;
  remote = lib.filter (p: p ? resolved && !(p.link or false)) packages;
  archives = map (p:
    assert lib.hasPrefix "https://registry.npmjs.org/" p.resolved;
    assert p ? integrity && (lib.hasPrefix "sha512-" p.integrity || lib.hasPrefix "sha256-" p.integrity);
    fetchurl {
      url = p.resolved;
      hash = p.integrity;
    }
  ) remote;
in
assert data.lockfileVersion == 3;
runCommand "commonground-npm-cache" { nativeBuildInputs = [ nodejs ]; } ''
  export HOME="$TMPDIR"
  export npm_config_cache="$out"
  export npm_config_offline=true npm_config_audit=false npm_config_fund=false npm_config_ignore_scripts=true
  mkdir -p "$out"
  for archive in ${lib.escapeShellArgs (map toString archives)}; do
    npm cache add "$archive" --offline
  done
  # Only the actual content cache is needed, not transient logs or timestamps.
  rm -rf "$out/_logs" "$out/_update-notifier-last-checked"
''
