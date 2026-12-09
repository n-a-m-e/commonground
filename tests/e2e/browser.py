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
            if sys.argv[2:] == ["--matrix-probe"]:
                assert (Path(sys.argv[1]) / "matrix-probe/index.html").is_file()
                page.on("console", lambda message: print("Matrix console:", message.type, message.text, flush=True))
                page.on("pageerror", lambda error: print("Matrix page error:", error, flush=True))
                page.on("requestfailed", lambda request: print("Matrix request failed:", request.url, request.failure, flush=True))
                page.route("**/*", lambda route: route.continue_() if route.request.url.startswith(url) else route.abort())
                page.goto(url + "matrix-probe/")
                try:
                    page.wait_for_function("['pass', 'fail'].includes(document.documentElement.dataset.matrixProbe)", timeout=60000)
                except Exception:
                    print("Matrix startup errors:", errors, flush=True)
                    print("Matrix loaded resources:", page.evaluate("performance.getEntriesByType('resource').map(x => x.name)"), flush=True)
                    raise
                assert page.evaluate("document.documentElement.dataset.matrixProbe") == "pass", errors
                assert not errors, errors
                print("Matrix candidate browser compatibility passed")
            elif sys.argv[2:] == ["--sql-probe"]:
                # Test-only output, hosted at a subpath. Never silently skip a missing probe.
                assert (Path(sys.argv[1]) / "sql-probe/index.html").is_file()
                page.route("**/*", lambda route: route.continue_() if route.request.url.startswith(url) else route.abort())
                page.goto(url + "sql-probe/")
                page.wait_for_function("['pass', 'fail'].includes(document.documentElement.dataset.sqlProbe)", timeout=60000)
                assert page.evaluate("document.documentElement.dataset.sqlProbe") == "pass", errors
                assert not errors, errors
                print("Bundler-free SQLDelight worker: create, insert, ordered query, rollback and reactive Flow invalidation passed")
            else:
                assert not sys.argv[2:], sys.argv[2:]
                assert not (Path(sys.argv[1]) / "sql-probe").exists()
                assert not (Path(sys.argv[1]) / "matrix-probe").exists()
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
