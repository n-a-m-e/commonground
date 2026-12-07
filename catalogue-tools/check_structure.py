"""Only project-specific invariants not enforced by the native Sphinx schema.

Sphinx is the sole parser of record data. This check uses its exported docname
to enforce repository layout, actual calendar dates and acyclic dependencies.
"""
import datetime
import json
import sys
from collections import Counter
from pathlib import Path

FOLDERS = {"goals": "goal", "features": "feature", "components": "component",
           "comparisons": "comparison", "requirements": "requirement",
           "decisions": "decision", "tests": "testcase"}

def validate(root, records):
    expected = {p.relative_to(root).with_suffix("").as_posix(): kind
                for folder, kind in FOLDERS.items()
                for p in (root / folder).glob("*/index.md")}
    errors = []
    seen = Counter()
    for ident, rec in records.items():
        doc = rec.get("docname")
        seen[doc] += 1
        if doc not in expected or rec.get("type") != expected[doc]:
            errors.append(f"{ident}: unexpected record location/type {doc}")
        if not rec.get("title"):
            errors.append(f"{ident}: missing title")
        try:
            datetime.date.fromisoformat(rec.get("reviewed_on") or "")
        except ValueError:
            errors.append(f"{ident}: invalid calendar date")
    for doc in sorted(expected):
        if seen[doc] != 1:
            errors.append(f"{doc}: expected one exported record, found {seen[doc]}")
    if not any(r.get("type") == "feature" for r in records.values()):
        errors.append("No feature records generated")
    visiting, visited = set(), set()
    def visit(ident):
        if ident in visiting:
            errors.append(f"{ident}: dependency cycle")
            return
        if ident in visited:
            return
        visiting.add(ident)
        for ref in records[ident].get("depends_on") or []:
            if ref not in records:
                errors.append(f"{ident}: unresolved dependency {ref}")
            else:
                visit(ref)
        visiting.remove(ident)
        visited.add(ident)
    for ident in records:
        visit(ident)
    return errors

def main():
    root = Path(sys.argv[1])
    data = json.loads(Path(sys.argv[2]).read_text(encoding="utf-8"))
    records = data["versions"][data["current_version"]]["needs"]
    errors = validate(root, records)
    if errors:
        raise SystemExit("\n".join(errors))
    print(f"Checked {len(records)} exported records against their source directories, calendar dates and dependencies.")

if __name__ == "__main__":
    main()
