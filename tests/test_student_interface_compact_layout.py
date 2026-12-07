from __future__ import annotations

import re
from pathlib import Path

from models.gcp import gcp_table_row

ROOT = Path(__file__).resolve().parents[1]


def read(relative: str) -> str:
    return (ROOT / relative).read_text(encoding="utf-8")


def test_gcp_table_row_preserves_existing_fields_and_adds_both_layer_names():
    record = {
        "gcp_id": "GCP-0042",
        "student_id": "17",
        "reference_layer_name": "Orthophoto 2024",
        "historical_layer_name": "Historical Atlas 1890",
        "reference": {"x": 500000.0, "y": 6200000.0},
        "historical": {"x": 500003.0, "y": 6200002.0},
        "offset_m": 3.61,
        "context_category_label": "Road intersection",
        "context_remark": "Stone bridge near the church",
        "status": "confirmed",
        "recorded_at": "2026-11-30T12:00:00+00:00",
    }

    row = gcp_table_row(record)

    assert row["reference_layer_name"] == "Orthophoto 2024"
    assert row["historical_layer_name"] == "Historical Atlas 1890"
    assert row["gcp_id"] == "GCP-0042"
    assert row["reference"] == "500000.000, 6200000.000"
    assert row["historical"] == "500003.000, 6200002.000"
    assert row["offset"] == "3.61 m"
    assert row["student"] == "17"
    assert row["context_category"] == "Road intersection"
    assert row["context_remark"] == "Stone bridge near the church"
    assert row["status"] == "confirmed"
    assert row["recorded_at"] == "2026-11-30T12:00:00+00:00"


def test_student_table_keeps_all_existing_columns_and_adds_map_names():
    layout = read("ui/layout.py")
    expected_fields = (
        "gcp_id", "reference_layer_name", "historical_layer_name",
        "reference", "historical", "offset", "context_category",
        "context_remark", "recorded_at",
    )
    for field in expected_fields:
        assert f'"field": "{field}"' in layout

    assert '"rowHeight": 26' in layout
    assert '"headerHeight": 28' in layout
    assert '"mode": "multiRow"' in layout


def test_assigned_coverage_status_targets_remain_in_layout_but_take_no_space():
    layout = read("ui/layout.py")
    assert 'id="student-coverage-status"' in layout
    assert 'id="student-reference-coverage-status"' in layout
    assert 'id="student-historical-coverage-status"' in layout
    assert 'style={"display": "none"}' in layout


def test_compact_table_css_reduces_table_height_and_cell_typography():
    css = read("assets/style.css")
    match = re.search(r"\.table-section\s*\{([^}]*)\}", css)
    assert match is not None
    assert re.search(r"height:\s*160px\s*;", match.group(1))
    assert ".table-section .ag-cell" in css
    assert ".table-section .ag-header-cell-text" in css
    assert "font-size: 10px !important" in css
