"""Regression tests for the deliberately small non-schema checks."""
import tempfile
from pathlib import Path
from copy import deepcopy
from check_structure import validate

with tempfile.TemporaryDirectory() as temp:
    root = Path(temp)
    for path in ("features/a/index.md", "components/b/index.md"):
        p = root / path
        p.parent.mkdir(parents=True)
        p.touch()
    good = {
        "F_A": {"docname": "features/a/index", "type": "feature", "title": "A", "reviewed_on": "2026-01-01", "depends_on": ["C_B"]},
        "C_B": {"docname": "components/b/index", "type": "component", "title": "B", "reviewed_on": "2026-01-01", "depends_on": []},
    }
    assert not validate(root, good)
    for name, mutate, diagnostic in [
        ("missing-record", lambda d: d.pop("C_B"), "expected one exported record"),
        ("multiple-records", lambda d: d.update(F_DUP=deepcopy(d["F_A"])), "found 2"),
        ("wrong-directory", lambda d: d["F_A"].update(docname="elsewhere/index"), "unexpected record location"),
        ("wrong-type", lambda d: d["F_A"].update(type="component"), "unexpected record location"),
        ("calendar-date", lambda d: d["F_A"].update(reviewed_on="2026-02-30"), "invalid calendar date"),
        ("cycle", lambda d: d["C_B"].update(depends_on=["F_A"]), "dependency cycle"),
        ("missing-title", lambda d: d["F_A"].update(title=""), "missing title"),
    ]:
        candidate = deepcopy(good)
        mutate(candidate)
        assert any(diagnostic in e for e in validate(root, candidate)), name
        print(f"PASS: {name}")
print("Structural checks: 8 cases passed")
