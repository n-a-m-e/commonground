"""Verify the native browser distribution actually starts at a non-root URL."""
from pathlib import Path
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import shutil
import sys
import tempfile
import threading
from functools import partial

from playwright.sync_api import sync_playwright

with tempfile.TemporaryDirectory() as directory:
    shutil.copytree(Path(sys.argv[1]), Path(directory) / "commonground")
    server = ThreadingHTTPServer(("127.0.0.1", 0),
        partial(SimpleHTTPRequestHandler, directory=directory))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    try:
        with sync_playwright() as p:
            browser = p.chromium.launch()
            page = browser.new_page()
            errors = []
            page.on("pageerror", lambda error: errors.append(str(error)))
            page.on("response", lambda response: errors.append(
                f"{response.status}: {response.url}") if response.status >= 400
                and not response.url.endswith("/favicon.ico") else None)
            page.goto(f"http://127.0.0.1:{server.server_port}/commonground/")
            page.locator("canvas").first.wait_for(state="visible", timeout=60_000)
            page.wait_for_timeout(1000)
            assert not errors, errors
            browser.close()
    finally:
        server.shutdown()
