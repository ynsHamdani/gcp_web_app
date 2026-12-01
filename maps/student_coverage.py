from __future__ import annotations

"""Student-assigned coverage overlays with immediate first-render geometry."""

import dash_leaflet as dl
from dash_extensions.javascript import Namespace

_EMPTY_FC = {"type": "FeatureCollection", "features": []}
_STUDENT_NS = Namespace("studentCoverage", "handlers")


def build_student_coverage_overlays(
    layers: list[dict] | None,
    map_kind: str,
    geojson_by_layer: dict | None = None,
) -> list:
    """Build checked overlays, using server-preloaded geometry when available.

    The initial geometry avoids a blank overlay while the first Dash viewport
    callback is waiting for Leaflet's initial bounds event. The normal
    viewport callback subsequently replaces it with the current-view subset.
    """
    if map_kind not in {"reference", "historical"}:
        raise ValueError("map_kind must be 'reference' or 'historical'.")

    geojson_by_layer = geojson_by_layer or {}
    overlays = []
    for item in layers or []:
        layer_id = str(item["coverage_layer_id"])
        label = (
            f"Assigned: {item['layer_name']} · v{item['version']} "
            f"({int(item['assigned_feature_count']):,})"
        )
        data = geojson_by_layer.get(layer_id) or _EMPTY_FC
        overlays.append(
            dl.Overlay(
                dl.GeoJSON(
                    id={"type": "student-coverage-geojson", "map": map_kind, "layer_id": layer_id},
                    data=data,
                    pane="student-coverage-pane",
                    style=_STUDENT_NS("polygonStyle"),
                    onEachFeature=_STUDENT_NS("onEachFeature"),
                    interactive=True,
                    bubblingMouseEvents=True,
                ),
                name=label,
                checked=True,
            )
        )
    return overlays


def install_student_coverage_overlays(
    map_component,
    layers: list[dict],
    map_kind: str,
    geojson_by_layer: dict | None = None,
):
    """Merge assigned polygons into the existing map control and register pane."""
    if map_kind not in {"reference", "historical"}:
        raise ValueError("map_kind must be 'reference' or 'historical'.")
    overlays = build_student_coverage_overlays(layers, map_kind, geojson_by_layer)
    if not overlays:
        return map_component

    map_children = list(map_component.children or [])
    control_id = f"{map_kind}-layer-control"
    control = next(
        (child for child in map_children if getattr(child, "id", None) == control_id),
        None,
    )

    legacy_control_id = f"{map_kind}-coverage-layer-control"
    legacy_control = next(
        (child for child in map_children if getattr(child, "id", None) == legacy_control_id),
        None,
    )
    legacy_overlays = list(getattr(legacy_control, "children", None) or []) if legacy_control else []
    if legacy_control is not None:
        map_children = [child for child in map_children if child is not legacy_control]

    if control is None:
        control = next(
            (child for child in map_children if isinstance(child, dl.LayersControl)),
            None,
        )

    if control is None:
        control = dl.LayersControl(
            id=control_id,
            position="bottomright",
            collapsed=True,
            children=[],
        )
        map_children.append(control)

    existing = list(getattr(control, "children", None) or [])

    def overlay_key(overlay):
        geojson = getattr(overlay, "children", None)
        component_id = getattr(geojson, "id", None)
        if isinstance(component_id, dict):
            return (
                component_id.get("type"),
                component_id.get("map"),
                str(component_id.get("layer_id", "")),
            )
        name = str(getattr(overlay, "name", ""))
        return ("legacy-name", name) if name else None

    existing_keys = {
        key for child in existing
        if (key := overlay_key(child)) is not None
    }
    additions = []
    for overlay in [*legacy_overlays, *overlays]:
        key = overlay_key(overlay)
        if key is not None and key not in existing_keys:
            additions.append(overlay)
            existing_keys.add(key)
    control.children = [*existing, *additions]

    existing_panes = [
        child for child in map_children
        if isinstance(child, dl.Pane)
        and getattr(child, "name", None) == "student-coverage-pane"
    ]
    pane = existing_panes[0] if existing_panes else dl.Pane(
        name="student-coverage-pane", style={"zIndex": 350}
    )
    map_children = [child for child in map_children if child not in existing_panes]
    control_index = map_children.index(control)
    map_children.insert(control_index, pane)

    map_component.children = map_children
    return map_component
