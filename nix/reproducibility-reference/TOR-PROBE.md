# tor-kmp native conformance pilot

This is a separate experimental branch, not a new application dependency.
It checks the native Rust/JNI boundary before adding the Kotlin wrapper to
the shared workspace.

Upstream: https://github.com/AndroidPoet/tor-kmp/tree/991d6c0adef6a61d46f90848088fd748336cdcb4
Native crate torkmp 0.1.0, arti-client 0.47.0, exact upstream Cargo.lock.
Upstream toolchain file pins Rust 1.93.0; CommonGround's pinned nixpkgs defaults
to Rust 1.99, which is deliberately tried first rather than adding another
compiler pin. This is a source revision, not a claim of released binary parity.

Run from a CommonGround checkout:

```sh
git clone https://github.com/AndroidPoet/tor-kmp /tmp/tor-kmp
git -C /tmp/tor-kmp checkout --detach 991d6c0adef6a61d46f90848088fd748336cdcb4
bash nix/verify-tor-native.sh /tmp/tor-kmp /tmp/tor-evidence
```

The script archives the exact committed native directory and uses the existing
flake.lock's nixpkgs, native buildRustPackage, importCargoLock and the JNI
feature. Cargo's dependency fetch is checksummed; compilation is sandboxed.
Install checks inspect the exported JNI symbols and load the resulting
shared library in the Nix JDK to exercise a harmless byte-array return.
Record the source commit, lock checksums, output hashes and build log.

This first test does not use released Maven native binaries or add Rust to
the application build. It does not prove independent reproducibility, Kotlin
wrapper or Ktor compatibility, live Tor connectivity, circuit isolation, DNS
leak prevention, mobile packaging or TorJS. No live network is used by the
JNI test. If successful, next independently rebuild the native artifact,
then test the actual tor-kmp Ktor API and fail-closed transport on Linux.
Do not change existing conformance gates or authorize deployment.

## First native build failure and repair (2026-12-09)

Run 48123733158 reached actual sandboxed Rust compilation using the upstream Cargo.lock. It failed at zstd-sys 2.1.2+zstd.1.5.7 because libzstd was missing from pkg-config. Inspected pinned Nixpkgs Arti packaging (pkgs/by-name/ar/arti/package.nix at 300bae71132bafa9129482de1f63f66e7dd22543): it supplies zstd as a normal build input. Use pinned pkgs.zstd (1.5.7) here, with no new crate version or toolchain. Do not copy unrelated OpenSSL/SQLite dependencies: tor-kmp explicitly uses rustls and static SQLite. Require Cargo --locked in addition to native offline build hook. Rerun only this isolated Tor workflow. No Kotlin wrapper, network connectivity or independent artifact equality established yet. No application or flake lock change.

## Native SQLite linker repair

Run 48147574205 compiled torkmp and reached final linking. The actual linker command uses dynamic `-lsqlite3` and `-lzstd`; it failed only on missing SQLite. Add the pinned Nixpkgs SQLite library to buildInputs, consistent with the upstream Nixpkgs Arti package. Preserve Cargo.lock, the compiler, feature selection and the offline JNI install check. This is a Linux package with a Nix runtime closure, not a portable standalone library. JNI execution and independent reproducibility remain unverified until CI passes.

## Successful native build and independent comparison

Run 48151682649 passed actual locked/offline release compilation, linked SQLite/Zstandard, exported the expected JNI symbols, loaded libtorkmp.so using the Nix JDK and returned 32 bytes via JNI. Evidence artifact 16209583891 SHA256 65cec2717d1293fbd871d570dfb60f2c2702aee685b9abdbaa8008e17edf05d6. Next gate uses two separate hosted runners, the same pinned upstream tree and read-only caches, requiring actual local cargo build and JNI execution in each log. Compare upstream revision, Cargo.lock and flake.lock checksums, native library SHA256 and package NAR hashes; do not compare timestamped logs. The second nix build invocation retrieves the already realized output path, not a forced recompilation. No Rust/Gradle dependency changes, no production deployment, no live Tor networking, and no claim of independent equality until comparison passes.
