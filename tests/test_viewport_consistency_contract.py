from __future__ import annotations

from contextlib import contextmanager
from pathlib import Path
from types import SimpleNamespace

import pytest

from services.coverage_assignment import viewport_simplification_tolerance
from storage.coverage_assignment_store import CoverageAssignmentStore

ROOT = Path(__file__).resolve().parents[1]


def read(relative: str) -> str:
    return (ROOT / relative).read_text(encoding="utf-8")


def test_polygon_tolerance_tracks_zoom_without_changing_feature_selection():
    bounds = {"west": 9.0, "south": 55.0, "east": 11.0, "north": 57.0}
    overview = viewport_simplification_tolerance(bounds, 7)
    detail = viewport_simplification_tolerance(bounds, 16)
    assert overview > detail > 0


def test_polygon_tolerance_rejects_invalid_bounds_and_zoom():
    with pytest.raises(ValueError):
        viewport_simplification_tolerance(
            {"west": 9, "south": 91, "east": 10, "north": 92}, 10
        )
    with pytest.raises(ValueError):
        viewport_simplification_tolerance(
            {"west": 9, "south": 55, "east": 10, "north": 56}, float("nan")
        )


class _Result:
    def __init__(self, rows):
        self.rows = rows

    def mappings(self):
        return self

    def all(self):
        return self.rows


class _Connection:
    def __init__(self, rows):
        self.rows = rows
        self.sql = ""
        self.params = None

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc, traceback):
        return False

    def execute(self, statement, params):
        self.sql = str(statement)
        self.params = params
        return _Result(self.rows)


class _Engine:
    def __init__(self, rows):
        self.connection = _Connection(rows)

    @contextmanager
    def connect(self):
        yield self.connection


def _polygon_row(feature_id):
    return {
        "coverage_feature_id": feature_id,
        "source_feature_key": f"cell-{feature_id}",
        "feature_label": f"Cell {feature_id}",
        "attributes": {"class": "forest"},
        "objective": "",
        "instructions": "",
        "geometry": {
            "type": "Polygon",
            "coordinates": [[[10.0, 56.0], [10.1, 56.0], [10.1, 56.1], [10.0, 56.0]]],
        },
    }


def test_polygon_store_returns_all_2501_features_instead_of_dropping_the_layer():
    rows = [_polygon_row(index) for index in range(1, 2502)]
    engine = _Engine(rows)
    store = CoverageAssignmentStore(SimpleNamespace(engine=engine))

    result = store.query_student_geojson(
        student_id=4,
        layer_id=8,
        bounds={"west": 9.0, "south": 55.0, "east": 11.0, "north": 57.0},
        zoom=7,
    )

    assert result["feature_count_in_view"] == 2501
    assert len(result["geojson"]["features"]) == 2501
    assert result["too_many_features"] is False
    assert engine.connection.params["tolerance"] == viewport_simplification_tolerance(
        {"west": 9.0, "south": 55.0, "east": 11.0, "north": 57.0}, 7
    )
    assert "LIMIT" not in engine.connection.sql.upper()
    assert "ORDER BY coverage_feature_id" in engine.connection.sql
    assert "ST_SimplifyPreserveTopology" in engine.connection.sql


def test_polygon_query_uses_spatial_filtering_before_full_feature_retrieval():
    engine = _Engine([])
    store = CoverageAssignmentStore(SimpleNamespace(engine=engine))
    store.query_student_geojson(
        student_id=4,
        layer_id=8,
        bounds={"west": 9.0, "south": 55.0, "east": 11.0, "north": 57.0},
        zoom=12,
    )
    sql = engine.connection.sql
    assert "f.geom && v.geom" in sql
    assert "ST_Intersects(f.geom, v.geom)" in sql
    assert "f.coverage_layer_id = :layer_id" in sql


def test_polygon_query_response_preserves_original_feature_ids_and_attributes():
    engine = _Engine([_polygon_row(23)])
    store = CoverageAssignmentStore(SimpleNamespace(engine=engine))
    result = store.query_student_geojson(
        student_id=4,
        layer_id=8,
        bounds={"west": 9.0, "south": 55.0, "east": 11.0, "north": 57.0},
        zoom=12,
    )
    feature = result["geojson"]["features"][0]
    assert feature["id"] == 23
    assert feature["properties"]["coverage_feature_id"] == 23
    assert feature["properties"]["attributes"] == {"class": "forest"}


def test_callbacks_retain_the_last_complete_layers_when_viewport_load_fails():
    callback = read("callbacks/student_coverage.py")
    assert "from dash import ALL, Input, Output, State, no_update" in callback
    assert '"keep_previous": True' in callback
    assert "previous complete layer set is retained" in callback
    assert "Number(response.request_id) !== Number(latestRequest.request_id)" in callback


def test_viewport_request_ids_prevent_out_of_order_response_replacement():
    shared = read("callbacks/shared_gcp.py")
    polygons = read("callbacks/student_coverage.py")
    assert 'request_id: oldId + 1' in shared
    assert "Number(response.request_id) !== Number(latestRequest.request_id)" in shared
    assert "Number(response.request_id) !== Number(latestRequest.request_id)" in polygons


def test_both_maps_retain_the_original_continuous_synchronization_handlers():
    source = read("maps/map_views.py")
    event_block = source.split("eventHandlers={", 1)[1].split("},", 1)[0]
    assert '"load": ns(' in event_block
    for event_name in ("drag", "dragend", "zoom", "zoomend"):
        assert f'"{event_name}": ns(' in event_block
    assert '"moveend": ns(' not in event_block
