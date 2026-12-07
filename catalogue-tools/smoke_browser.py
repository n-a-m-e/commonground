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
            url = f"http://127.0.0.1:{server.server_port}/commonground/"
            is_catalogue = (Path(sys.argv[1]) / "features/catalogue.json").is_file()
            if is_catalogue:
                with page.expect_response(lambda r: r.url.endswith("/features/catalogue.json"), timeout=60000) as response:
                    page.goto(url)
                assert response.value.status == 200
                data = response.value.json()
                assert data["schema_version"] == 1 and any(r["type"] == "feature" for r in data["records"])
                page.wait_for_function("document.documentElement.dataset.catalogueReady === 'true'", timeout=60000)
            else:
                page.goto(url)
            page.locator("canvas").first.wait_for(state="visible", timeout=60_000)
            page.wait_for_timeout(1000)
            assert not errors, errors
            browser.close()
    finally:
        server.shutdown()
