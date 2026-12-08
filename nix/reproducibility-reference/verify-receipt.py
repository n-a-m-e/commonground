#!/usr/bin/env python3
"""Validate the independently observed same-run receipt before regression checks."""
import hashlib
import json
import os
from pathlib import Path

d = json.loads((Path(os.environ["RUNNER_TEMP"]) / "reference-receipt/verification.json").read_text())
assert d["schema_version"] == 1 and d["result"] == "pass" and not d["release_authorized"]
assert d["package"] == "split"
assert d["producer"]["repository"] == os.environ["GITHUB_REPOSITORY"]
assert d["producer"]["run_id"] == os.environ["GITHUB_RUN_ID"]
assert d["producer"]["commit"] == os.environ["GITHUB_SHA"]
assert set(d["checks"]) == {
    "independent_file_equality", "independent_nar_equality",
    "producer_a_manifest_integrity", "producer_b_manifest_integrity",
}
assert all(d["checks"].values())
assert d["builders"]["a"]["observed_nar"] == d["builders"]["b"]["observed_nar"]
for name in ("flake.lock", "gradle/libs.versions.toml", "nix/reproducibility-reference/deps.json"):
    assert hashlib.sha256(Path(name).read_bytes()).hexdigest() == d["lock_sha256"][name], name
with open(os.environ["GITHUB_ENV"], "a") as env:
    env.write("EXPECTED_NAR=" + d["builders"]["a"]["observed_nar"] + "\n")
