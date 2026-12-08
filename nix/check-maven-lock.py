"""Check native Gradle dependency manifests against the approved Maven roots.

Nixpkgs owns toolchains and fetchNpmDeps owns npm archives. The native recorder
can split URLs between top-level and nested keys, so check the roots directly.
New Maven repositories require an explicit reviewed policy change.
"""
import json
import sys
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


if __name__ == "__main__":
    for path in sys.argv[1:]:
        validate(path)
