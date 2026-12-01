from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(relative: str) -> str:
    return (ROOT / relative).read_text(encoding="utf-8")


def test_each_map_uses_one_cluster_layer_for_own_and_peer_points():
    maps = read("maps/map_views.py")
    assert 'id=f"{map_kind}-combined-gcp-geojson"' in maps
    map_factory = maps.split("def _create_map(", 1)[1].split("def create_reference_map(", 1)[0]
    assert map_factory.count("dl.GeoJSON(") == 1
    assert "cluster=True" in map_factory
    assert "combined_gcp_ns(\"pointToLayer\")" in maps
    assert "shared_gcp_ns" not in maps
    assert "-shared-gcp-geojson" not in maps
    assert 'id=f"{map_kind}-pending-gcp-layer"' in maps


def test_original_map_synchronization_events_are_restored_for_both_maps():
    maps = read("maps/map_views.py")
    event_block = maps.split("eventHandlers={", 1)[1].split("},", 1)[0]
    for event in ("load", "drag", "dragend", "zoom", "zoomend"):
        assert f'"{event}": ns(' in event_block
    assert '"moveend": ns(' not in event_block


def test_personal_and_shared_features_are_merged_before_cluster_rendering():
    geojson = read("services/shared_gcp_geojson.py")
    callback = read("callbacks/shared_gcp.py")
    assert "build_combined_gcp_geojson(own_records or [], peer_points, map_kind)" in callback
    assert '"ownership": "mine"' in geojson
    assert '"ownership": "other"' in geojson
    assert '"read_only": True' in geojson
    assert '"read_only": False' in geojson


def test_peer_markers_are_amber_non_interactive_and_never_identified():
    js = read("assets/combined_gcp.js")
    assert 'properties.ownership === "other"' in js
    assert 'fillColor: "#f59e0b"' in js
    assert 'interactive: false' in js
    assert 'properties.ownership === "mine" && properties.gcp_id' in js
    assert "bindPopup" not in js


def test_cluster_sizes_use_soft_green_density_gradient():
    css = read("assets/shared_gcp.css")
    expected = {
        "small": ("#dcfce7", (220, 252, 231)),
        "medium": ("#22c55e", (34, 197, 94)),
        "large": ("#166534", (22, 101, 52)),
    }

    channel_values = []
    for size, (color, rgb) in expected.items():
        assert f".marker-cluster-{size}" in css
        assert css.count(f"background-color: {color} !important") == 1
        channel_values.append(rgb)

    # Each size is progressively stronger: all RGB channels decrease from
    # pale green (small) through medium to the deepest green (large).
    for lighter, darker in zip(channel_values, channel_values[1:]):
        assert all(light > dark for light, dark in zip(lighter, darker))

    assert "#475569" not in css


def test_peer_query_has_no_result_cap_or_grid_centroid_relocation():
    store = read("storage/shared_gcp_store.py")
    assert "def list_points_for_student" in store
    assert "ST_Intersects" in store
    assert "ORDER BY g." in store
    query = store.split('sql = f"""', 1)[1]
    assert "LIMIT" not in query.upper()
    assert "ST_SnapToGrid" not in query
    assert "AVG(" not in query.upper()


def test_old_viewport_responses_cannot_overwrite_the_current_map_state():
    callback = read("callbacks/shared_gcp.py")
    assert 'request_id: oldId + 1' in callback
    assert "Number(response.request_id) !== Number(latestRequest.request_id)" in callback
    assert 'Input(map_id, "bounds")' in callback
    assert 'Input(map_id, "zoom")' in callback
    assert 'Input("gcp-records", "data")' in callback
    assert 'store.list_points_for_student(' in callback


def test_pending_marker_remains_separate_and_historical_pending_point_is_draggable():
    source = read("maps/pending_gcp.py")
    assert '"draggable": map_kind == "historical"' in source
    assert '"dragend": _gcp_ns("captureHistoricalDrag")' in source
    callbacks = read("callbacks/gcp.py")
    assert "build_pending_gcp_layer_children" in callbacks
    assert 'Output("reference-pending-gcp-layer", "children")' in callbacks
    assert 'Output("historical-pending-gcp-layer", "children")' in callbacks


def test_combined_request_stores_exist_for_both_maps():
    layout = read("ui/layout.py")
    assert 'id="reference-combined-gcp-request"' in layout
    assert 'id="historical-combined-gcp-request"' in layout
    assert 'id="shared-gcp-reference-response"' in layout
    assert 'id="shared-gcp-historical-response"' in layout


def test_shared_points_do_not_use_raster_pair_filters_or_identifying_fields():
    store = read("storage/shared_gcp_store.py")
    query = store.split('sql = f"""', 1)[1]
    select_clause = query.split("FROM public.gcps AS g", 1)[0]
    assert "g.student_id <> %s" in query
    assert "g.gcp_status = 'confirmed'" in query
    assert "contributor.is_active = TRUE" in query
    assert "contributor.user_role IN ('student', 'admin', 'super_admin')" in query
    assert "reference_layer_id" not in query
    assert "historical_layer_id" not in query
    for private_field in ("gcp_id", "username", "email", "context_remark", "recorded_at"):
        assert private_field not in select_clause
