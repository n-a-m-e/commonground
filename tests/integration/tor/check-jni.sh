#!/usr/bin/env bash
set -euo pipefail
library="$1"
bridge="$2"
nm -D "$library" > "$TMPDIR/torkmp-symbols"
grep -F 'Java_io_github_androidpoet_tor_internal_TorBridge_create' "$TMPDIR/torkmp-symbols"
grep -F 'Java_io_github_androidpoet_tor_internal_TorBridge_bootstrap' "$TMPDIR/torkmp-symbols"
grep -F 'Java_io_github_androidpoet_tor_internal_TorBridge_randomBytes' "$TMPDIR/torkmp-symbols"
mkdir -p "$TMPDIR/jni-probe"
cp "$bridge" "$TMPDIR/jni-probe/TorBridge.java"
javac -d "$TMPDIR/jni-probe" "$TMPDIR/jni-probe/TorBridge.java"
java -cp "$TMPDIR/jni-probe" io.github.androidpoet.tor.internal.TorBridge "$library"
