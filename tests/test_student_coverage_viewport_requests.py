from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def test_both_map_request_and_response_stores_exist_in_the_layout():
    source = (ROOT / "ui" / "layout.py").read_text(encoding="utf-8")
    for map_kind in ("reference", "historical"):
        assert f'id="{map_kind}-coverage-request"' in source
        assert f'id="{map_kind}-coverage-response"' in source


def test_coverage_callback_versions_requests_and_guards_the_response_on_the_client():
    source = (ROOT / "callbacks" / "student_coverage.py").read_text(encoding="utf-8")
    assert "request_id: oldId + 1" in source
    assert "Number(response.request_id) !== Number(latestRequest.request_id)" in source
    assert '"keep_previous": True' in source
    assert "previous complete layer set is retained" in source


def test_viewport_error_handling_never_returns_exception_details_to_students():
    source = (ROOT / "callbacks" / "student_coverage.py").read_text(encoding="utf-8")
    assert "logger.exception(" in source
    assert "Assigned work areas are temporarily unavailable" in source
    assert "str(exc)" not in source
