#!/usr/bin/env python3
"""Verify two extracted build outputs against producer manifests and each other."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess

p = argparse.ArgumentParser(description=__doc__)
p.add_argument("a", type=Path, nargs="?")
p.add_argument("b", type=Path, nargs="?")
p.add_argument("--package", choices=("split", "web", "wasm-reference"), default="split")
p.add_argument("--inputs-only", action="store_true")
p.add_argument("--locks", type=Path, required=True)
p.add_argument("--producer-run")
p.add_argument("--producer-commit")
p.add_argument("--receipt", type=Path)
p.add_argument("--report", type=Path)
args = p.parse_args()

def sha(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()

def inspect(directory, expected_inputs):
    output = directory / "output"
    nar = subprocess.check_output(
        ["nix", "hash", "path", "--type", "sha256", str(output)], text=True
    ).strip()
    # Match the producing workflow's sorted SHA-256 list, including path names.
    files = subprocess.check_output(
        ["bash", "-o", "pipefail", "-c",
         "find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum"],
        cwd=output, text=True
    )
    declared_inputs = (directory / "inputs.txt").read_text()
    declared_nar = (directory / "nar-hash.txt").read_text().strip()
    declared_files = (directory / "files.txt").read_text()
    return {
        "observed_nar": nar,
        "declared_nar": declared_nar,
        "observed_files_manifest_sha256": hashlib.sha256(files.encode()).hexdigest(),
        "file_count": len(files.splitlines()),
        "checks": {
            "input_manifest": declared_inputs == expected_inputs,
            "nar_manifest": nar == declared_nar,
            "file_manifest": files == declared_files,
        },
    }, files

# One authoritative input list for builders and verifier.
paths = ["flake.lock", "gradle/libs.versions.toml"]
if args.package == "split":
    paths.append("nix/reproducibility-reference/deps.json")
else:
    root = "nix/compose-catalogue" if args.package == "web" else "nix/wasm-reference"
    paths.extend(f"{root}/{name}" for name in ("deps.json", "npm/package-lock.json", "npm/cache.hash"))
lock_hashes = {name: sha(args.locks / name) for name in paths}
expected_inputs = "".join(f"{digest}  {name}\n" for name, digest in lock_hashes.items())
if args.inputs_only:
    print(expected_inputs, end="")
    raise SystemExit(0)
if not all((args.a, args.b, args.producer_run, args.producer_commit, args.receipt, args.report)):
    p.error("Verification requires two evidence directories, producer identity, receipt and report")
a, files_a = inspect(args.a, expected_inputs)
b, files_b = inspect(args.b, expected_inputs)
checks = {
    "producer_a_manifest_integrity": all(a["checks"].values()),
    "producer_b_manifest_integrity": all(b["checks"].values()),
    "independent_nar_equality": a["observed_nar"] == b["observed_nar"],
    "independent_file_equality": files_a == files_b,
}
passed = all(checks.values())
locked = json.loads((args.locks / "flake.lock").read_text())
nodes = locked["nodes"]
inputs = nodes[locked["root"]]["inputs"]
receipt = {
    "schema_version": 1,
    "result": "pass" if passed else "fail",
    "producer": {
        "repository": "n-a-m-e/commonground",
        "run_id": args.producer_run,
        "commit": args.producer_commit,
        "note": "Producer identity is supplied by verification workflow, not a signed attestation.",
    },
    "verifier_commit": os.environ.get("GITHUB_SHA"),
    "target": "x86_64-linux",
    "package": args.package,
    "locked_inputs": {name: nodes[node]["locked"] for name, node in inputs.items()},
    "lock_sha256": lock_hashes,
    "builders": {"a": a, "b": b},
    "checks": checks,
    "release_authorized": False,
}
if not passed:
    args.report.parent.mkdir(parents=True, exist_ok=True)
    # A diagnostic failure cannot override the failed verification gate.
    try:
        result = subprocess.run(
            [
                "nix", "shell", "--no-update-lock-file",
                "--inputs-from", "path:" + str(args.locks.resolve()),
                "nixpkgs#diffoscopeMinimal", "--command", "diffoscope",
                "--html", str(args.report), "--",
                str(args.a / "output"), str(args.b / "output"),
            ],
            timeout=300, check=False
        )
        receipt["diffoscope_exit_code"] = result.returncode
        receipt["difference_report_present"] = args.report.is_file()
    except (OSError, subprocess.TimeoutExpired) as exc:
        receipt["difference_report_error"] = str(exc)

args.receipt.parent.mkdir(parents=True, exist_ok=True)
args.receipt.write_text(json.dumps(receipt, indent=2, sort_keys=True) + "\n")
print(json.dumps(receipt, indent=2, sort_keys=True))
raise SystemExit(0 if passed else 1)
