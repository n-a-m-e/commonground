"""Validate the generated public needs.json, using only the standard library."""
import datetime as dt
import json
import re
import sys
from pathlib import Path

data = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
version = data["current_version"]
records = data["versions"][version]["needs"]
errors = []
decision = {"Proposed", "Research", "Agreed", "Superseded"}
delivery = {"Planned", "In progress", "Prototype", "Implemented", "Tested", "Released", "Retired"}
prefixes = {"feature":"F_", "goal":"G_", "component":"C_", "comparison":"CMP_", "requirement":"R_", "decision":"D_", "testcase":"T_"}
targets = {"goals":{"goal"}, "uses":{"component"}, "depends_on":{"feature","component"}, "compared_with":{"comparison"}, "requires":{"requirement"}, "belongs_to":{"feature"}, "affects":{"feature","component","requirement"}, "verifies":{"requirement"}, "supersedes":{"feature","decision"}}
today = dt.date.today()
feature_count = 0
for ident, rec in records.items():
    typ = rec.get("type")
    if typ not in prefixes or not ident.startswith(prefixes[typ]):
        errors.append(f"{ident}: invalid type or prefix")
    if not rec.get("title"):
        errors.append(f"{ident}: missing title")
    try:
        reviewed = dt.date.fromisoformat(rec.get("reviewed_on") or "")
        if reviewed > today:
            errors.append(f"{ident}: future review date")
        if (today - reviewed).days > 180:
            print(f"REVIEW DUE: {ident}")
    except ValueError:
        errors.append(f"{ident}: invalid review date")
    if rec.get("review_state") not in {"Seeded", "Needs review", "Reviewed"}:
        errors.append(f"{ident}: invalid review state")
    if typ == "feature":
        feature_count += 1
        for field in ("summary", "approach", "tracking", "goals", "uses", "compared_with"):
            if not rec.get(field):
                errors.append(f"{ident}: missing {field}")
        if rec.get("beneficiary") not in {"User", "Operator", "Both"}:
            errors.append(f"{ident}: invalid beneficiary")
        if rec.get("status") not in decision or rec.get("delivery") not in delivery:
            errors.append(f"{ident}: invalid maturity status")
        if rec.get("delivery") in {"Tested", "Released"} and rec.get("review_state") != "Reviewed":
            errors.append(f"{ident}: claims delivery without review")
        if not re.fullmatch(r"COM-\d+(,\s*COM-\d+)*", rec.get("tracking") or ""):
            errors.append(f"{ident}: invalid tracking references")
    if typ == "comparison" and not (rec.get("source_url") or "").startswith("https://"):
        errors.append(f"{ident}: missing source URL")
    for field, allowed in targets.items():
        for ref in rec.get(field) or []:
            if ref not in records or records[ref].get("type") not in allowed:
                errors.append(f"{ident}: invalid {field} target {ref}")
# Strict dependency cycles only. Other relationship cycles may be meaningful.
visiting, visited = set(), set()
def visit(ident):
    if ident in visiting:
        errors.append(f"{ident}: dependency cycle")
        return
    if ident in visited:
        return
    visiting.add(ident)
    for ref in records[ident].get("depends_on") or []:
        if ref in records:
            visit(ref)
    visiting.remove(ident)
    visited.add(ident)
for ident in records:
    visit(ident)
if not feature_count:
    errors.append("No feature records generated")
if errors:
    print("\n".join(errors), file=sys.stderr)
    raise SystemExit(1)
print(f"Validated {feature_count} features and {len(records)} total records.")
