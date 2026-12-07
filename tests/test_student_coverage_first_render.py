from __future__ import annotations

from pathlib import Path

import dash_leaflet as dl

from maps import map_views
from maps.student_coverage import build_student_coverage_overlays, install_student_coverage_overlays

ROOT = Path(__file__).resolve().parents[1]


def _layers():
    return [{
        "coverage_layer_id": "42",
        "layer_name": "Atlas polygons",
        "version": 1,
        "assigned_feature_count": 2,
    }]


def _geojson():
    return {
        "42": {
            "type": "FeatureCollection",
            "features": [{
                "type": "Feature",
                "id": 7,
                "geometry": {
                    "type": "Polygon",
                    "coordinates": [[[10.0, 56.0], [10.1, 56.0], [10.1, 56.1], [10.0, 56.1], [10.0, 56.0]]],
                },
                "properties": {"coverage_feature_id": 7, "feature_label": "Work area 7"},
            }],
        }
    }


def test_assigned_overlay_is_populated_on_first_render_not_empty():
    overlays = build_student_coverage_overlays(_layers(), "reference", _geojson())
    assert len(overlays) == 1
    assert overlays[0].checked is True
    assert overlays[0].children.data["features"][0]["id"] == 7
    assert overlays[0].children.pane == "student-coverage-pane"


def test_both_maps_install_preloaded_geometry_in_their_primary_control():
    for kind in ("reference", "historical"):
        control = dl.LayersControl(id=f"{kind}-layer-control", children=[])
        map_component = dl.Map(id=f"{kind}-map", children=[control])
        install_student_coverage_overlays(map_component, _layers(), kind, geojson_by_layer=_geojson())
        assert len(control.children) == 1
        assert control.children[0].children.data["features"][0]["id"] == 7
        assert any(
            isinstance(child, dl.Pane) and child.name == "student-coverage-pane"
            for child in map_component.children
        )


def test_raster_rebuild_keeps_preloaded_coverage_geojson(monkeypatch):
    monkeypatch.setattr(map_views, "raster_asset_from_registry", lambda item: object())
    monkeypatch.setattr(
        map_views,
        "create_raster_overlay",
        lambda asset, filename, layer_type, opacity=1.0: dl.Overlay(
            dl.GeoJSON(id={"type": "raster-test", "name": filename}),
            name=filename,
            checked=True,
        ),
    )
    children = map_views.build_layer_children(
        [],
        "reference-raster-layer",
        coverage_layers=_layers(),
        coverage_geojson=_geojson(),
    )
    coverage = next(
        item for item in children
        if isinstance(item, dl.Overlay) and item.name.startswith("Assigned:")
    )
    assert coverage.children.data["features"][0]["id"] == 7


def test_initial_coverage_geometry_flows_from_layout_into_raster_callbacks():
    app_source = (ROOT / "app1.py").read_text(encoding="utf-8")
    controls_source = (ROOT / "ui" / "controls.py").read_text(encoding="utf-8")
    layout_source = (ROOT / "ui" / "layout.py").read_text(encoding="utf-8")
    raster_source = (ROOT / "callbacks" / "raster.py").read_text(encoding="utf-8")
    store_source = (ROOT / "storage" / "coverage_assignment_store.py").read_text(encoding="utf-8")

    assert "list_student_geojson(" in app_source
    assert "geojson_by_layer=student_coverage_geojson" in app_source
    assert "student_coverage_geojson=student_coverage_geojson" in controls_source
    assert 'id="student-coverage-geojson-registry"' in layout_source
    assert raster_source.count('State("student-coverage-geojson-registry", "data")') == 2
    assert raster_source.count("coverage_geojson=student_coverage_geojson") == 2
    assert "def list_student_geojson(" in store_source


def test_viewport_callback_preserves_existing_geometry_on_transient_failures():
    callback = (ROOT / "callbacks" / "student_coverage.py").read_text(encoding="utf-8")
    assert '"keep_previous": True' in callback
    assert "previous complete layer set is retained" in callback
    assert "Number(response.request_id) !== Number(latestRequest.request_id)" in callback
    assert "request_id: oldId + 1" in callback
    assert "logger.exception(" in callback
    assert "Assigned work areas are temporarily unavailable." in callback
    assert "str(exc)" not in callback

def test_assigned_polygon_style_has_visible_translucent_fill():
    source = (ROOT / "assets" / "student_coverage_map.js").read_text(encoding="utf-8")
    assert 'fillColor: "#2dd4bf"' in source
    assert "fillOpacity: 0.18" in source
    assert "weight: 2.5" in source
