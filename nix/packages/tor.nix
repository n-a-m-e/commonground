# Native tor-kmp packaging; not yet connected to application networking.
# src is the native directory extracted from the pinned upstream Git revision.
{ src }:
let
  pkgs = import (builtins.getFlake ("path:" + toString ../../.)).inputs.nixpkgs {
    system = "x86_64-linux";
  };
  source = builtins.path { path = src; name = "tor-kmp-native-991d6c0"; };
in pkgs.rustPlatform.buildRustPackage {
  pname = "commonground-tor-kmp-native-probe";
  version = "0.1.0-991d6c0";
  src = source;
  cargoLock.lockFile = source + "/Cargo.lock";
  buildFeatures = [ "jni" ];
  cargoBuildFlags = [ "--locked" "--lib" ];
  nativeBuildInputs = with pkgs; [ pkg-config cmake perl jdk binutils ];
  # Match the native libraries required by the observed linker flags.
  buildInputs = [ pkgs.zstd pkgs.sqlite ];
  # Upstream integration tests can require live Tor. This gate is offline JNI only.
  doCheck = false;
  installPhase = ''
    runHook preInstall
    lib=$(find target -path '*/release/libtorkmp.so' -type f -print -quit)
    test -n "$lib"
    mkdir -p "$out/lib"
    cp "$lib" "$out/lib/libtorkmp.so"
    runHook postInstall
  '';
  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    bash ${../../tests/integration/tor/check-jni.sh} "$out/lib/libtorkmp.so" ${../../tests/integration/tor/TorBridge.java}
    runHook postInstallCheck
  '';
  meta = {
    description = "Native Arti/JNI package with offline install check";
    platforms = [ "x86_64-linux" ];
  };
}
