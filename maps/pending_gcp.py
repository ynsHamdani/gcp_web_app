from __future__ import annotations

"""Build only the transient, editable pending GCP markers."""

import dash_leaflet as dl
from dash_extensions.javascript import Namespace

_gcp_ns = Namespace("gcpMapGcp", "handlers")


def build_pending_gcp_layer_children(pending: dict | None, map_kind: str):
    """Return the pending marker, separate from the combined confirmed layer."""
    if map_kind not in {"reference", "historical"}:
        raise ValueError("map_kind must be 'reference' or 'historical'.")

    if not pending:
        return []

    position = pending.get(map_kind) or {}
    if position.get("lat") is None or position.get("lon") is None:
        return []

    marker_kwargs = {
        "id": f"pending-{map_kind}-gcp-marker",
        "position": [float(position["lat"]), float(position["lon"])],
        "draggable": map_kind == "historical",
        "bubblingMouseEvents": False,
        "opacity": 0.95,
        "title": (
            "Pending GCP — reference point"
            if map_kind == "reference"
            else "Pending GCP — drag to adjust historical position"
        ),
    }
    if map_kind == "historical":
        marker_kwargs["eventHandlers"] = {"dragend": _gcp_ns("captureHistoricalDrag")}
    return [dl.Marker(**marker_kwargs)]
