"""Exercise the production Sphinx schema directly, independently of Python validators."""
import pathlib
import shutil
import subprocess
import sys
import tempfile

catalogue = pathlib.Path(sys.argv[1]).resolve()
fence = "`" * 3
def record(kind, title, ident, **fields):
    values = {"id": ident, "reviewed_on": "2026-01-01", "review_state": "Reviewed", **fields}
    return f"{fence}{{{kind}}} {title}\n" + "".join(f":{k}: {v}\n" for k, v in values.items()) + f"\nExample record.\n{fence}\n\n"

feature = record("feature", "Example feature", "F_TEST", summary="Summary",
                 approach="Approach", tracking="COM-1", beneficiary="Both", status="Agreed",
                 delivery="Planned", goals="G_TEST", uses="C_TEST", compared_with="CMP_TEST")
valid = "# Schema fixture\n\n" + record("goal", "Goal", "G_TEST") + record("component", "Component", "C_TEST") + record("comparison", "Comparison", "CMP_TEST", source_url="https://example.org") + feature
# Each mutation must cause a real schema or directive diagnostic, not an unrelated setup failure.
cases = [
    ("valid", valid, None),
    ("missing-summary", valid.replace(":summary: Summary\n", ""), ("summary",)),
    ("missing-approach", valid.replace(":approach: Approach\n", ""), ("approach",)),
    ("missing-component", valid.replace(":uses: C_TEST\n", ""), ("uses",)),
    ("missing-comparison", valid.replace(":compared_with: CMP_TEST\n", ""), ("compared_with",)),
    ("missing-goal", valid.replace(":goals: G_TEST\n", ""), ("goals",)),
    ("wrong-target-type", valid.replace(":goals: G_TEST", ":goals: C_TEST"), ("goals", "C_TEST")),
    ("unknown-target", valid.replace(":goals: G_TEST", ":goals: G_MISSING"), ("G_MISSING",)),
    ("invalid-beneficiary", valid.replace(":beneficiary: Both", ":beneficiary: Invalid"), ("beneficiary",)),
    ("invalid-status", valid.replace(":status: Agreed", ":status: Invalid"), ("status",)),
    ("invalid-delivery", valid.replace(":delivery: Planned", ":delivery: Invalid"), ("delivery",)),
    ("invalid-tracking", valid.replace(":tracking: COM-1", ":tracking: INVALID"), ("tracking",)),
    ("invalid-review", valid.replace(":review_state: Reviewed", ":review_state: Invalid"), ("review_state",)),
    ("unreviewed-release", valid.replace(feature, feature.replace(":delivery: Planned", ":delivery: Released").replace(":review_state: Reviewed", ":review_state: Seeded")), ("review_state",)),
    ("invalid-date-format", valid.replace("2026-01-01", "not-a-date"), ("reviewed_on",)),
    ("invalid-comparison-url", valid.replace("https://example.org", "http://example.org"), ("source_url",)),
    ("duplicate-id", valid + feature, ("F_TEST",)),
]
# Each declared type must reject an ID valid globally but belonging to another type.
for kind, prefix in {
    "goal": "G_", "feature": "F_", "component": "C_", "comparison": "CMP_",
    "requirement": "R_", "decision": "D_", "testcase": "T_",
}.items():
    wrong_id = "F_WRONG" if kind == "goal" else "G_WRONG"
    # Keep the valid fixture intact, adding one record with a wrong type prefix.
    extra = record(kind, "Wrong prefix", wrong_id,
                   **({"source_url": "https://example.org"} if kind == "comparison" else
                      {"summary": "Summary", "approach": "Approach", "tracking": "COM-1",
                       "beneficiary": "Both", "status": "Agreed", "delivery": "Planned",
                       "goals": "G_TEST", "uses": "C_TEST", "compared_with": "CMP_TEST"}
                       if kind == "feature" else {}))
    cases.append((f"wrong-id-prefix-{kind}", valid + extra, (wrong_id,)))
with tempfile.TemporaryDirectory() as temp:
    root = pathlib.Path(temp)
    for name, body, expected in cases:
        src = root / name / "src"
        src.mkdir(parents=True)
        for filename in ("ubproject.toml", "schemas.json"):
            shutil.copyfile(catalogue / filename, src / filename)
        # Use the exact production schema; avoid theme/asset warnings from a miniature fixture.
        (src / "conf.py").write_text("project = 'Schema fixture'\nextensions = ['myst_parser', 'sphinx_needs']\nneeds_from_toml = 'ubproject.toml'\n")
        (src / "index.md").write_text(body)
        result = subprocess.run([sys.executable, "-m", "sphinx", "-b", "html", "-W", "--keep-going", str(src), str(src.parent / "out")], text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        if expected is None:
            assert result.returncode == 0, result.stdout
            first = src.parent / "out" / "needs.json"
            assert first.exists(), result.stdout
            second = src.parent / "repeat"
            subprocess.run([sys.executable, "-m", "sphinx", "-b", "html", "-W", "-E", str(src), str(second)], check=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            assert first.read_bytes() == (second / "needs.json").read_bytes(), "Native needs.json is not byte-reproducible"
            assert (first.parent / "index.html").read_bytes() == (second / "index.html").read_bytes(), "Native HTML is not byte-reproducible"
            print("PASS: reproducible JSON and HTML")
        else:
            assert result.returncode != 0, f"{name}: invalid record was accepted"
            diagnostic = "\n".join(line for line in result.stdout.splitlines() if any(word in line for word in ("WARNING", "ERROR", "Field:", "Need path:", "Schema path:", "Schema message:", "User message:")))
            assert all(token.lower() in diagnostic.lower() for token in expected), f"{name}: unrelated failure\n{result.stdout}"
        print(f"PASS: {name}")
print(f"Native schema: {len(cases)} cases passed")
