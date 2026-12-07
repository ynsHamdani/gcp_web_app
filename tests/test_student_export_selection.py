from services.gcp_export import filter_gcp_export_records


def _records():
    return [
        {"gcp_id": "GCP-1", "student_id": "7"},
        {"gcp_id": "GCP-2", "student_id": "7"},
        {"gcp_id": "GCP-3", "student_id": "7"},
    ]


def test_export_defaults_to_all_student_records_when_nothing_is_selected():
    records, selected = filter_gcp_export_records(_records(), None)
    assert [row["gcp_id"] for row in records] == ["GCP-1", "GCP-2", "GCP-3"]
    assert selected is False

    empty_records, empty_selected = filter_gcp_export_records(_records(), [])
    assert [row["gcp_id"] for row in empty_records] == ["GCP-1", "GCP-2", "GCP-3"]
    assert empty_selected is False


def test_export_filters_to_all_selected_ids_in_table_order_from_server_records():
    records, selected = filter_gcp_export_records(
        _records(), [{"gcp_id": "GCP-3"}, {"gcp_id": "GCP-1"}]
    )
    assert [row["gcp_id"] for row in records] == ["GCP-1", "GCP-3"]
    assert selected is True


def test_unknown_or_invalid_selected_ids_never_fall_back_to_export_all():
    records, selected = filter_gcp_export_records(
        _records(), [{"gcp_id": "NOT-MY-GCP"}, {"unexpected": "shape"}]
    )
    assert records == []
    assert selected is True


def test_student_table_supports_multi_selection_and_preserves_single_delete_safety():
    from pathlib import Path

    root = Path(__file__).resolve().parents[1]
    layout = (root / "ui" / "layout.py").read_text(encoding="utf-8")
    callback = (root / "callbacks" / "gcp.py").read_text(encoding="utf-8")
    assert '\"rowSelection\": {\"mode\": \"multiRow\", \"checkboxes\": True, \"headerCheckbox\": True, \"enableClickSelection\": True}' in layout
    assert "Select one GCP to enable deletion." in callback
    assert "Select exactly one GCP to delete." in callback
    assert 'gcp_id = selected_rows[0].get("gcp_id") if selected_rows else None' in callback


def test_export_callback_reads_selected_rows_but_fetches_authoritative_student_records():
    from pathlib import Path

    root = Path(__file__).resolve().parents[1]
    callback = (root / "callbacks" / "export.py").read_text(encoding="utf-8")
    assert 'State("gcp-table", "selectedRows")' in callback
    assert 'gcp_store.list_for_student(int(current_user.get_id()))' in callback
    assert "filter_gcp_export_records(records, selected_rows)" in callback
