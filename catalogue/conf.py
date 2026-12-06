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
needs_id_required = True
needs_id_regex = r"^(G|F|C|CMP|R|D|T)_[A-Z0-9_]+$"
needs_types = [
    dict(directive=kind, title=label, prefix=prefix, color="#DDE8EA", style="node")
    for kind, label, prefix in [
        ("goal", "Goal", "G_"), ("feature", "Feature", "F_"),
        ("component", "Component", "C_"), ("comparison", "Comparison", "CMP_"),
        ("requirement", "Requirement", "R_"), ("decision", "Decision", "D_"),
        ("testcase", "Test", "T_"),
    ]
]
def string_field():
    return {"schema": {"type": "string"}, "nullable": True}
needs_fields = {key: string_field() for key in [
    "beneficiary", "delivery", "summary", "approach", "tracking",
    "reviewed_on", "review_state", "source_url",
]}
needs_links = {
    name: {"outgoing": outgoing, "incoming": incoming, "target_types": targets}
    for name, outgoing, incoming, targets in [
        ("goals", "Contributes to", "Supported by", ["goal"]),
        ("uses", "Uses", "Used by", ["component"]),
        ("depends_on", "Depends on", "Required by", ["feature", "component"]),
        ("compared_with", "Compared with", "Comparison for", ["comparison"]),
        ("requires", "Requires", "Required by", ["requirement"]),
        ("belongs_to", "Belongs to", "Requirements", ["feature"]),
        ("affects", "Affects", "Affected by", ["feature", "component", "requirement"]),
        ("verifies", "Verifies", "Verified by", ["requirement"]),
        ("supersedes", "Supersedes", "Superseded by", ["feature", "decision"]),
    ]
}
needs_build_json = True
needs_json_remove_defaults = False
needs_table_style = "datatables"
needs_table_page_size = 25
