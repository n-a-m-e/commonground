"""Generate a versioned public JSON snapshot and equivalent Kotlin data.

Input is the validated, canonical source export (Sphinx export parity is
checked separately before publication). No runtime network or JSON parser.
Do not include private tracker descriptions or arbitrary HTML.
"""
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

def quote(value):
    # JSON string escapes are valid Kotlin string escapes for these UTF-8
    # fields; Kotlin additionally interpolates dollar signs.
    return json.dumps(value, ensure_ascii=False).replace("$", "\\$")

def kotlin_value(value):
    if isinstance(value, list):
        return "listOf(" + ", ".join(map(quote, value)) + ")"
    return quote(value)

def generate_kotlin(data):
    lines = [
        "// Generated from validated catalogue records. DO NOT EDIT.",
        "package commonground.catalogue",
        "",
        "internal object GeneratedCatalogue {",
        "    val snapshot = CatalogueSnapshot(",
        "        schemaVersion = 1,",
        "        sourceRevision = " + quote(data["source_revision"]) + ",",
        "        records = listOf(",
    ]
    names = {"type": "kind", "review_state": "reviewState", "reviewed_on": "reviewedOn",
             "source_url": "sourceUrl", "depends_on": "dependsOn",
             "compared_with": "comparedWith", "belongs_to": "belongsTo"}
    for record in data["records"]:
        lines.append("            CatalogueRecord(")
        for field, value in record.items():
            lines.append("                " + names.get(field, field) + " = " + kotlin_value(value) + ",")
        lines.append("            ),")
    lines.extend(["        ),", "    )", "}", ""])
    return "\n".join(lines)

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path)
    parser.add_argument("json_output", type=Path)
    parser.add_argument("kotlin_output", type=Path, nargs="?")
    args = parser.parse_args()
    data = snapshot(json.loads(args.source.read_text(encoding="utf-8")))
    for path in filter(None, (args.json_output, args.kotlin_output)):
        path.parent.mkdir(parents=True, exist_ok=True)
    args.json_output.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    if args.kotlin_output:
        args.kotlin_output.write_text(generate_kotlin(data), encoding="utf-8")
    print("Generated catalogue snapshot: " + str(len(data["records"])) + " records")

if __name__ == "__main__":
    main()
