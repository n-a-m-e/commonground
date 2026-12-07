"""Time-dependent checks, intentionally outside cached Nix derivations."""
import argparse
import datetime as dt
import json
from pathlib import Path

parser = argparse.ArgumentParser()
parser.add_argument("needs", type=Path)
parser.add_argument("--as-of", type=dt.date.fromisoformat, default=dt.date.today())
args = parser.parse_args()
data = json.loads(args.needs.read_text(encoding="utf-8"))
records = data["versions"][data["current_version"]]["needs"]
future = []
due = []
for ident, record in sorted(records.items()):
    reviewed = dt.date.fromisoformat(record["reviewed_on"])
    if reviewed > args.as_of:
        future.append(ident)
    elif (args.as_of - reviewed).days > 180:
        due.append(ident)
for ident in due:
    print(f"REVIEW DUE: {ident}")
for ident in future:
    print(f"INVALID FUTURE REVIEW DATE: {ident}")
print(f"As of {args.as_of}: {len(due)} due, {len(future)} future dates.")
if future:
    raise SystemExit(1)
