"""Check native Gradle and npm locks against approved dependency sources.

Nixpkgs owns toolchains and fetchNpmDeps owns npm archives. The native recorder
can split URLs between top-level and nested keys, so check the roots directly.
New Maven repositories require an explicit reviewed policy change.
"""
import argparse
import json
import re
from pathlib import Path

MAVEN_ROOTS = (
    "https://repo.maven.apache.org/maven2",
    "https://plugins.gradle.org/m2",
    "https://dl.google.com/dl/android/maven2",
)


def validate(path):
    data = json.loads(Path(path).read_text())
    roots = [key for key in data if not key.startswith("!")]
    if data.get("!version") != 1 or not roots:
        raise SystemExit(f"{path}: missing native dependency manifest")
    for root in roots:
        if not any(root == prefix or root.startswith(prefix + "/") for prefix in MAVEN_ROOTS):
            raise SystemExit(f"{path}: unexpected dependency repository: {root}")


def validate_npm(directory):
    lock = directory / "package-lock.json"
    data = json.loads(lock.read_text())
    if data.get("lockfileVersion") != 3:
        raise SystemExit(f"{lock}: expected npm lockfile version 3")
    for name, package in data["packages"].items():
        if "resolved" in package and not package.get("link", False):
            if not (package.get("integrity", "").startswith(("sha512-", "sha256-"))
                    and package["resolved"].startswith("https://registry.npmjs.org/")):
                raise SystemExit(f"{lock}: unexpected npm source or integrity: {name}")
    if not re.fullmatch(r"sha256-[A-Za-z0-9+/]{43}=\n?", (directory / "cache.hash").read_text()):
        raise SystemExit(f"{directory}: invalid npm cache hash")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("manifests", nargs="*", type=Path)
    parser.add_argument("--npm-dir", action="append", type=Path, default=[])
    args = parser.parse_args()
    if not (args.manifests or args.npm_dir):
        parser.error("Provide at least one Maven manifest or npm directory")
    for path in args.manifests:
        validate(path)
    for directory in args.npm_dir:
        validate_npm(directory)
