# Shared source preparation and npm policy for locked builds and explicit recording.
{ writeShellScript, nodejs, binaryen }:
writeShellScript "commonground-wasm-config" ''
  configureWasmSource() {
    if [[ "$1" == reference ]]; then
      python3 ${./wasm-reference/web-only.py}
    fi
    cat ${./wasm-tools.gradle.kts} >> build.gradle.kts
    printf '\n%s\n' 'kotlin.js.yarn=false' >> gradle.properties
  }

  configureWasmEnvironment() {
    export CG_NODE="${nodejs}/bin/node" CG_BINARYEN="${binaryen}/bin/wasm-opt"
    export npm_config_audit=false npm_config_fund=false npm_config_ignore_scripts=true
    export npm_config_update_notifier=false
  }
''
