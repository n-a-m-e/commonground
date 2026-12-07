"""Public documentation only; no application runtime."""
import os

project = "CommonGround"
author = "CommonGround contributors"
release = "0.1"
extensions = ["myst_parser", "sphinx_needs"]
root_doc = "index"
exclude_patterns = ["_build", "**/.DS_Store"]
html_theme = "alabaster"
html_title = "CommonGround feature catalogue"
html_static_path = ["_static"]
html_css_files = ["catalogue.css"]
html_show_sourcelink = False
html_copy_source = False
html_last_updated_fmt = "%Y-%m-%d"
html_context = {"source_revision": os.environ.get("GITHUB_SHA", "local build")}
needs_from_toml = "ubproject.toml"
