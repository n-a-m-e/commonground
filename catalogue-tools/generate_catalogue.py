"""Select public fields from validated Sphinx-Needs export; no source generation."""
import argparse
import json
import os
from pathlib import Path

def snapshot(data):
    records = data["versions"][data["current_version"]]["needs"]
    result = []
    for ident, rec in sorted(records.items()):
        result.append({
            "id": ident,
            **{key: rec.get(key) or "" for key in (
                "type", "title", "summary", "approach", "beneficiary",
                "status", "delivery", "review_state", "reviewed_on",
                "source_url", "tracking",
            )},
            **{key: sorted(rec.get(key) or []) for key in (
                "goals", "uses", "depends_on", "compared_with", "requires",
                "belongs_to", "affects", "verifies", "supersedes",
            )},
        })
    return {"schema_version": 1, "source_revision": os.environ.get("GITHUB_SHA", "local build"), "records": result}

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path)
    parser.add_argument("json_output", type=Path)
    args = parser.parse_args()
    data = snapshot(json.loads(args.source.read_text(encoding="utf-8")))
    args.json_output.parent.mkdir(parents=True, exist_ok=True)
    args.json_output.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Generated public catalogue: {len(data['records'])} records")

if __name__ == "__main__":
    main()
