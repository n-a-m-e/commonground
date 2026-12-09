"""Structural guard for the single CommonGround workspace (COM-60).

This is a layout check, not proof of runtime security or release eligibility.
Run from the repository root with Python 3.
"""
from pathlib import Path
import subprocess
import sys

root = Path(__file__).resolve().parents[1]
tracked = set(subprocess.check_output(["git", "-C", str(root), "ls-files", "-z"]).decode().rstrip("\0").split("\0"))
errors = []
def require(condition, message):
    if not condition:
        errors.append(message)

for name in ("flake.nix", "flake.lock", "settings.gradle.kts", "gradle/libs.versions.toml",
             "tests/README.md", "tools/README.md", "docs/repository-architecture.md"):
    require(name in tracked, f"Missing required file: {name}")
for name in ("flake.nix", "flake.lock", "settings.gradle.kts", "settings.gradle", "libs.versions.toml"):
    expected = {"gradle/libs.versions.toml"} if name == "libs.versions.toml" else (set() if name == "settings.gradle" else {name})
    found = {p for p in tracked if Path(p).name == name}
    require(found == expected, f"Unexpected workspace inputs: {found ^ expected}")
for name in ("canonical-importmap.py", "prepare-sql-worker.py", "sql-worker-LICENSE.txt", "test-canonical-importmap.py", "wasm-tools.gradle.kts"):
    require(f"tools/build/{name}" in tracked, f"Missing migrated build utility: {name}")
    require(f"nix/{name}" not in tracked, f"Obsolete build utility location: {name}")
require("shared/data/build.gradle.kts" in tracked, "Missing shared client data module")
# :sqlProbe is the existing shared/data library identity, retained to preserve the
# reviewed npm workspace. Do not allow it to point at a cross-module test project.
require('project(":sqlProbe").projectDir = file("shared/data")' in (root / "settings.gradle.kts").read_text(),
        "Client SQLDelight project must resolve to shared/data")
for p in tracked:
    require(not p.startswith(("experiments/", "nix/server/tests/", "sqlProbe/")), f"Obsolete location: {p}")
    require(p not in {"nix/TorBridge.java", "nix/verify-tor-native.sh", "nix/tor-native-probe.nix",
                      "nix/application-conformance.sh", "nix/update-locks.sh", "nix/update-npm-lock.sh",
                      "catalogue-tools/smoke_browser.py"}, f"Moved file reintroduced: {p}")
    if p.startswith(("core/", "shared/", "webApp/", "server/")) and p.endswith(".gradle.kts"):
        s = (root / p).read_text()
        # A narrow guard for explicit dependencies on known test-only projects.
        # Runtime artifact inspection remains a separate requirement.
        import re
        require(not re.search(r'(?:api|implementation|runtimeOnly)\s*\(\s*project\(\s*["\']:(?:tests(?::[^"\']*)?|matrixProbe)["\']', s),
                f"Product dependency on test project: {p}")
if errors:
    print("\n".join(errors), file=sys.stderr)
    sys.exit(1)
print("Single workspace and migrated repository boundaries verified")
