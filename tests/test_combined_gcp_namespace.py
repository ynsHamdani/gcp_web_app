from __future__ import annotations

import ast
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def test_combined_gcp_javascript_namespace_is_bound_at_module_scope_before_map_factory():
    source = (ROOT / "maps" / "map_views.py").read_text(encoding="utf-8")
    tree = ast.parse(source)

    declarations = []
    for index, node in enumerate(tree.body):
        if isinstance(node, ast.Assign) and any(
            isinstance(target, ast.Name) and target.id == "combined_gcp_ns"
            for target in node.targets
        ):
            declarations.append((index, node))
        elif isinstance(node, ast.AnnAssign) and isinstance(node.target, ast.Name) and node.target.id == "combined_gcp_ns":
            declarations.append((index, node))

    assert len(declarations) == 1, "combined_gcp_ns must have exactly one module-level binding"
    declaration_index, declaration = declarations[0]
    assert isinstance(declaration, ast.Assign)
    assert isinstance(declaration.value, ast.Call)
    assert isinstance(declaration.value.func, ast.Name) and declaration.value.func.id == "Namespace"
    assert [arg.value for arg in declaration.value.args] == ["combinedGcp", "handlers"]

    map_factory_indices = [
        index for index, node in enumerate(tree.body)
        if isinstance(node, ast.FunctionDef) and node.name == "_create_map"
    ]
    assert len(map_factory_indices) == 1
    assert declaration_index < map_factory_indices[0]

    javascript = (ROOT / "assets" / "combined_gcp.js").read_text(encoding="utf-8")
    assert "window.combinedGcp" in javascript
    assert "window.combinedGcp.handlers" in javascript
