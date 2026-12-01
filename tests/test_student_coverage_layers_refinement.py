from __future__ import annotations

from pathlib import Path

import dash_leaflet as dl

from maps import map_views
from maps.student_coverage import install_student_coverage_overlays

ROOT = Path(__file__).resolve().parents[1]


def test_assigned_polygons_are_added_to_the_existing_primary_layers_control():
    control = dl.LayersControl(id="reference-layer-control", children=[])
    map_component = dl.Map(id="reference-map", children=[control, dl.LayerGroup(id="reference-gcp-layer")])
    assignments = [{
        "coverage_layer_id": "42",
        "layer_name": "Atlas polygons",
        "version": 1,
        "assigned_feature_count": 5,
    }]

    install_student_coverage_overlays(map_component, assignments, "reference")

    controls = [child for child in map_component.children if isinstance(child, dl.LayersControl)]
    assert len(controls) == 1
    assert controls[0].id == "reference-layer-control"
    assert any(
        isinstance(child, dl.Overlay)
        and child.name == "Assigned: Atlas polygons · v1 (5)"
        and child.checked is True
        for child in controls[0].children
    )
    pane_index = next(
        i for i, child in enumerate(map_component.children)
        if isinstance(child, dl.Pane) and child.name == "student-coverage-pane"
    )
    control_index = map_component.children.index(control)
    assert pane_index < control_index

    # Re-installing the same registry must not duplicate a layer-control entry.
    install_student_coverage_overlays(map_component, assignments, "reference")
    assert len(controls[0].children) == 1


def test_raster_layer_control_rebuild_keeps_uploaded_rasters_and_assigned_polygons(monkeypatch):
    assignments = [{
        "coverage_layer_id": "42",
        "layer_name": "Atlas polygons",
        "version": 1,
        "assigned_feature_count": 5,
    }]

    monkeypatch.setattr(map_views, "raster_asset_from_registry", lambda item: object())
    monkeypatch.setattr(
        map_views,
        "create_raster_overlay",
        lambda asset, filename, layer_type, opacity=1.0: dl.Overlay(
            dl.GeoJSON(id={"type": "test-raster", "name": filename}),
            name=filename,
            checked=True,
        ),
    )

    children = map_views.build_layer_children(
        [{"name": "Uploaded orthophoto", "opacity": 0.75}],
        "reference-raster-layer",
        basemap_provider="osm",
        coverage_layers=assignments,
    )

    assert any(
        isinstance(child, dl.Overlay) and child.name == "Uploaded orthophoto"
        for child in children
    )
    assert any(
        isinstance(child, dl.Overlay)
        and child.name == "Assigned: Atlas polygons · v1 (5)"
        for child in children
    )


def test_student_raster_callbacks_pass_the_assignment_registry_on_rebuild():
    source = (ROOT / "callbacks" / "raster.py").read_text(encoding="utf-8")
    assert source.count('State("student-coverage-layer-registry", "data")') == 2
    assert source.count("coverage_layers=student_coverage_layers") == 2


def test_shared_gcp_status_strip_is_removed_and_cluster_palette_is_gradual_green():
    layout = (ROOT / "ui" / "layout.py").read_text(encoding="utf-8")
    css = (ROOT / "assets" / "shared_gcp.css").read_text(encoding="utf-8")
    callback = (ROOT / "callbacks" / "shared_gcp.py").read_text(encoding="utf-8")

    assert 'id="shared-gcp-status"' not in layout
    assert 'Output(status_id, "children")' not in callback
    assert ".marker-cluster-small" in css
    assert ".marker-cluster-medium" in css
    assert ".marker-cluster-large" in css
    assert "#dcfce7" in css and "#22c55e" in css and "#166534" in css


def test_distinct_coverage_versions_are_not_deduplicated_by_display_label():
    control = dl.LayersControl(id="reference-layer-control", children=[])
    map_component = dl.Map(
        id="reference-map",
        children=[control, dl.LayerGroup(id="reference-gcp-layer")],
    )
    assignments = [
        {
            "coverage_layer_id": "42",
            "layer_name": "Atlas polygons",
            "version": 1,
            "assigned_feature_count": 5,
        },
        {
            "coverage_layer_id": "84",
            "layer_name": "Atlas polygons",
            "version": 1,
            "assigned_feature_count": 5,
        },
    ]

    install_student_coverage_overlays(map_component, assignments, "reference")
    coverage_overlays = [
        child for child in control.children
        if isinstance(child, dl.Overlay)
    ]
    assert len(coverage_overlays) == 2
    assert {
        child.children.id["layer_id"] for child in coverage_overlays
    } == {"42", "84"}


def test_historical_coverage_overlay_uses_historical_pattern_id():
    control = dl.LayersControl(id="historical-layer-control", children=[])
    map_component = dl.Map(
        id="historical-map",
        children=[control, dl.LayerGroup(id="historical-gcp-layer")],
    )
    assignments = [{
        "coverage_layer_id": "84",
        "layer_name": "Atlas polygons",
        "version": 1,
        "assigned_feature_count": 5,
    }]

    install_student_coverage_overlays(map_component, assignments, "historical")
    overlay = next(child for child in control.children if isinstance(child, dl.Overlay))
    assert overlay.children.id == {
        "type": "student-coverage-geojson",
        "map": "historical",
        "layer_id": "84",
    }


def test_legacy_coverage_layer_control_is_merged_without_leaving_a_second_control():
    primary = dl.LayersControl(id="reference-layer-control", children=[])
    legacy_overlay = dl.Overlay(
        dl.GeoJSON(
            id={"type": "student-coverage-geojson", "map": "reference", "layer_id": "42"}
        ),
        name="Assigned: Atlas polygons · v1 (5)",
        checked=True,
    )
    legacy = dl.LayersControl(
        id="reference-coverage-layer-control",
        children=[legacy_overlay],
    )
    map_component = dl.Map(
        id="reference-map",
        children=[primary, legacy, dl.LayerGroup(id="reference-gcp-layer")],
    )
    assignments = [{
        "coverage_layer_id": "42",
        "layer_name": "Atlas polygons",
        "version": 1,
        "assigned_feature_count": 5,
    }]

    install_student_coverage_overlays(map_component, assignments, "reference")
    controls = [child for child in map_component.children if isinstance(child, dl.LayersControl)]
    assert controls == [primary]
    assert len(primary.children) == 1


def test_existing_coverage_pane_is_moved_before_primary_control_on_upgrade():
    control = dl.LayersControl(id="reference-layer-control", children=[])
    old_pane = dl.Pane(name="student-coverage-pane", style={"zIndex": 350})
    map_component = dl.Map(
        id="reference-map",
        # This order reflects the older helper: primary control first, pane later.
        children=[control, dl.LayerGroup(id="reference-gcp-layer"), old_pane],
    )
    assignments = [{
        "coverage_layer_id": "42",
        "layer_name": "Atlas polygons",
        "version": 1,
        "assigned_feature_count": 5,
    }]

    install_student_coverage_overlays(map_component, assignments, "reference")
    panes = [
        (index, child) for index, child in enumerate(map_component.children)
        if isinstance(child, dl.Pane) and child.name == "student-coverage-pane"
    ]
    assert len(panes) == 1
    assert panes[0][0] < map_component.children.index(control)
