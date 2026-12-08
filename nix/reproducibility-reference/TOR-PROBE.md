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
