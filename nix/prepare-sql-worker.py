"""Experimental SQLDelight 2.2.1 packaging without Webpack; no worker protocol changes."""
import sys
from pathlib import Path
from shutil import copyfile

modules, out = map(Path, sys.argv[1:])
worker = modules / "@cashapp/sqldelight-sqljs-worker/sqljs.worker.js"
text = worker.read_text()
for old, new in (
    ('import initSqlJs from "sql.js";', 'importScripts("./sql-wasm.js");'),
    ("locateFile: file => '/sql-wasm.wasm'", 'locateFile: file => new URL(file, self.location.href).href'),
):
    if text.count(old) != 1:
        raise RuntimeError(f"Upstream SQLDelight worker changed: {old!r}")
    text = text.replace(old, new, 1)
(out / "sqljs.worker.js").write_text(text)
for name in ("sql-wasm.js", "sql-wasm.wasm"):
    copyfile(modules / "sql.js/dist" / name, out / name)
