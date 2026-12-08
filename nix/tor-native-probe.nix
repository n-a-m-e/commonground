# Isolated native tor-kmp experiment; does not enter the application's Gradle graph.
# src must be the native directory extracted from the pinned upstream Git revision.
{ src }:
let
  pkgs = import (builtins.getFlake ("path:" + toString ../.)).inputs.nixpkgs {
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
  # Match Nixpkgs' native libraries required by the observed linker flags.
  # Nix's build environment links SQLite dynamically despite the upstream feature.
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
    nm -D "$out/lib/libtorkmp.so" > "$TMPDIR/torkmp-symbols"
    grep -F 'Java_io_github_androidpoet_tor_internal_TorBridge_create' "$TMPDIR/torkmp-symbols"
    grep -F 'Java_io_github_androidpoet_tor_internal_TorBridge_bootstrap' "$TMPDIR/torkmp-symbols"
    grep -F 'Java_io_github_androidpoet_tor_internal_TorBridge_randomBytes' "$TMPDIR/torkmp-symbols"
    mkdir -p "$TMPDIR/jni-probe"
    cp ${./TorBridge.java} "$TMPDIR/jni-probe/TorBridge.java"
    javac -d "$TMPDIR/jni-probe" "$TMPDIR/jni-probe/TorBridge.java"
    java -cp "$TMPDIR/jni-probe" io.github.androidpoet.tor.internal.TorBridge "$out/lib/libtorkmp.so"
    runHook postInstallCheck
  '';
  meta = {
    description = "Experimental offline native Arti/JNI packaging check";
    platforms = [ "x86_64-linux" ];
  };
}
