from __future__ import annotations

import ast
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def test_security_header_hook_does_not_trigger_database_backed_user_loading():
    source = (ROOT / "auth" / "__init__.py").read_text(encoding="utf-8")
    tree = ast.parse(source)
    hook = next(
        node for node in ast.walk(tree)
        if isinstance(node, ast.FunctionDef) and node.name == "add_security_headers"
    )
    names = {node.id for node in ast.walk(hook) if isinstance(node, ast.Name)}
    assert "current_user" not in names


def test_database_operational_error_returns_generic_503_without_details():
    source = (ROOT / "auth" / "__init__.py").read_text(encoding="utf-8")
    assert "@server.errorhandler(OperationalError)" in source
    assert "status=503" in source
    assert "The application database is temporarily unreachable." in source
    assert "error.__traceback__" in source  # detailed diagnostic retained server-side
    assert 'description=f"Could not load upload-size configuration: {exc}"' not in source


def test_all_dynamic_responses_are_marked_private_without_authentication_lookup():
    source = (ROOT / "auth" / "__init__.py").read_text(encoding="utf-8")
    tree = ast.parse(source)
    hook = next(
        node for node in ast.walk(tree)
        if isinstance(node, ast.FunctionDef) and node.name == "add_security_headers"
    )
    names = {node.id for node in ast.walk(hook) if isinstance(node, ast.Name)}
    assert "current_user" not in names
    assert "not is_static_asset" in source


def _cluster_inner_fill(css: str, size: str) -> str:
    """Read the actual inner-cluster background, not unrelated text/border colors."""
    selector = re.compile(
        rf"\.marker-cluster-{re.escape(size)}\s+div\s*\{{(?P<body>[^{{}}]*)\}}",
        re.IGNORECASE | re.DOTALL,
    )
    matches = list(selector.finditer(css))
    assert len(matches) == 1, f"Expected one inner CSS rule for {size} clusters."
    fill = re.search(
        r"\bbackground-color\s*:\s*(#[0-9a-fA-F]{6})\s*(?:!important\s*)?;",
        matches[0].group("body"),
        re.IGNORECASE,
    )
    assert fill is not None, f"No explicit background-color for {size} clusters."
    return fill.group(1).lower()


def _relative_luminance(hex_color: str) -> float:
    """Calculate WCAG relative luminance to verify a genuine darkening progression."""
    channels = [int(hex_color[index:index + 2], 16) / 255.0 for index in (1, 3, 5)]
    linear = [value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4 for value in channels]
    return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]


def test_cluster_density_tint_darkens_from_small_to_medium_to_large():
    css = (ROOT / "assets" / "shared_gcp.css").read_text(encoding="utf-8")
    expected = {
        "small": "#dcfce7",
        "medium": "#22c55e",
        "large": "#166534",
    }
    actual = {size: _cluster_inner_fill(css, size) for size in expected}
    assert actual == expected

    luminance = [_relative_luminance(actual[size]) for size in ("small", "medium", "large")]
    assert luminance[0] > luminance[1] > luminance[2], (
        "Cluster fills must become progressively darker from small to medium to large."
    )
