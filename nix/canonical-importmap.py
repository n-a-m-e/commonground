"""Canonical serialization for Kotlin's generated, static import map.

Require the exact known loader format, reject duplicate keys and preserve
every mapping. No executable statements or binary sections are discarded.
"""
import json
import pathlib
import sys

PREFIX = "const script = document.createElement('script');\nscript.type = 'importmap';\nscript.textContent = JSON.stringify("
SUFFIX = ");\ndocument.currentScript.after(script);"


def unique(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError(f"duplicate import-map key: {key}")
        result[key] = value
    return result


def canonicalize(source):
    text = source.rstrip("\n")
    if not text.startswith(PREFIX) or not text.endswith(SUFFIX):
        raise ValueError("unexpected Kotlin import-map loader format")
    data = json.loads(text[len(PREFIX):-len(SUFFIX)], object_pairs_hook=unique)
    if not isinstance(data, dict) or set(data) != {"imports"}:
        raise ValueError("unexpected import-map structure")
    imports = data["imports"]
    if not isinstance(imports, dict) or not all(isinstance(v, str) for v in imports.values()):
        raise ValueError("unexpected import-map values")
    return PREFIX + json.dumps(data, indent=4, sort_keys=True, ensure_ascii=True) + SUFFIX + "\n"


if __name__ == "__main__":
    path = pathlib.Path(sys.argv[1])
    path.write_text(canonicalize(path.read_text(encoding="utf-8")), encoding="utf-8")
