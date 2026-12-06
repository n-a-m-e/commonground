"""Validate canonical source and generate Compose/public JSON together."""
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

def run(*args):
    subprocess.run([sys.executable, *map(str, args)], cwd=ROOT, check=True)

def main():
    if len(sys.argv) != 3:
        raise SystemExit("Usage: build_snapshot.py JSON_OUTPUT KOTLIN_OUTPUT")
    json_output, kotlin_output = (Path(arg).resolve() for arg in sys.argv[1:])
    with tempfile.TemporaryDirectory() as tmp:
        source = Path(tmp) / "source-needs.json"
        run("catalogue-tools/check_source.py", "catalogue", "--source-json", source)
        run("catalogue-tools/validate.py", source)
        run("catalogue-tools/generate_compose.py", source, json_output, kotlin_output)

if __name__ == "__main__":
    main()
