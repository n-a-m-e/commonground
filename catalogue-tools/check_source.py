"""Check canonical MyST records before Sphinx and compare with its exported data.

No external dependencies. The parser intentionally accepts only the documented
one-record-per-directory format, not arbitrary Markdown or Sphinx syntax.
"""
import argparse
import json
import re
from pathlib import Path

KINDS = {
    "goals": "goal", "features": "feature", "components": "component",
    "comparisons": "comparison", "requirements": "requirement",
    "decisions": "decision", "tests": "testcase",
}
LINKS = ("goals", "uses", "depends_on", "compared_with", "requires",
         "belongs_to", "affects", "verifies", "supersedes")
FIELDS = ("title", "type", "beneficiary", "status", "delivery", "summary",
          "approach", "tracking", "reviewed_on", "review_state", "source_url")
PATTERN = re.compile(r"^" + r"\x60{3}\{(" + "|".join(KINDS.values()) +
                     r")\} ([^\n]+)\n((?::[^\n]+\n)+)", re.M)

def collect(root):
    records = {}
    errors = []
    for folder, kind in KINDS.items():
        for path in sorted((root / folder).glob("*/index.md")):
            matches = list(PATTERN.finditer(path.read_text(encoding="utf-8")))
            if len(matches) != 1:
                errors.append(f"{path}: expected one canonical record")
                continue
            m = matches[0]
            record = {"type": m[1], "title": m[2]}
            for line in m[3].splitlines():
                field, _, value = line[1:].partition(":")
                if field in record:
                    errors.append(f"{path}: duplicate field {field}")
                record[field] = value.strip()
            ident = record.get("id", "")
            if not ident or ident in records:
                errors.append(f"{path}: missing or duplicate ID {ident}")
                continue
            if record["type"] != kind:
                errors.append(f"{path}: wrong record type")
            for field in LINKS:
                record[field] = [x.strip() for x in record.get(field, "").split(",") if x.strip()]
            records[ident] = record
    if not records:
        errors.append("No canonical records found")
    if errors:
        raise ValueError("\n".join(errors))
    return records

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("root", type=Path)
    parser.add_argument("--export", type=Path)
    parser.add_argument("--source-json", type=Path)
    args = parser.parse_args()
    records = collect(args.root)
    if args.source_json:
        args.source_json.parent.mkdir(parents=True, exist_ok=True)
        args.source_json.write_text(json.dumps({
            "current_version": "source",
            "versions": {"source": {"needs": records}},
        }, indent=2), encoding="utf-8")
    if args.export:
        data = json.loads(args.export.read_text(encoding="utf-8"))
        generated = data["versions"][data["current_version"]]["needs"]
        missing = sorted(set(records) - set(generated))
        extra = sorted(set(generated) - set(records))
        errors = []
        if missing or extra:
            errors.append(f"Record mismatch: missing={missing}, extra={extra}")
        for ident in set(records) & set(generated):
            for field in FIELDS:
                expected = records[ident].get(field)
                actual = generated[ident].get(field)
                if expected is not None and actual != expected:
                    errors.append(f"{ident}: exported {field} differs from source")
            for field in LINKS:
                if sorted(records[ident][field]) != sorted(generated[ident].get(field) or []):
                    errors.append(f"{ident}: exported {field} differs from source")
        if errors:
            raise ValueError("\n".join(errors))
    print(f"Checked {len(records)} canonical records; export parity checked: {bool(args.export)}")

if __name__ == "__main__":
    main()
