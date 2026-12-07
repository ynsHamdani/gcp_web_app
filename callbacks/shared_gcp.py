from __future__ import annotations

"""Load one unified, race-safe GCP cluster layer per student map."""

from dash import Input, Output, State, no_update
from flask import current_app
from flask_login import current_user

from services.shared_gcp_geojson import build_combined_gcp_geojson
from storage.shared_gcp_store import SharedGCPStore

_EMPTY_FC = {"type": "FeatureCollection", "features": []}


def _bounds_to_bbox(bounds) -> tuple[float, float, float, float] | None:
    """Convert Dash Leaflet bounds to (west, south, east, north)."""
    if not bounds:
        return None
    try:
        if isinstance(bounds, dict):
            south_west = bounds.get("_southWest") or bounds.get("southWest")
            north_east = bounds.get("_northEast") or bounds.get("northEast")
            if not isinstance(south_west, dict) or not isinstance(north_east, dict):
                return None
            west = south_west.get("lng", south_west.get("lon"))
            south = south_west.get("lat")
            east = north_east.get("lng", north_east.get("lon"))
            north = north_east.get("lat")
        else:
            if len(bounds) != 2 or len(bounds[0]) != 2 or len(bounds[1]) != 2:
                return None
            south, west = bounds[0]
            north, east = bounds[1]
        bbox = (float(west), float(south), float(east), float(north))
        SharedGCPStore._validate_bounds(bbox)
        return bbox
    except (TypeError, ValueError, KeyError, IndexError, OverflowError):
        return None


def _viewport_request_client_callback(app, map_kind: str) -> None:
    """Version data/viewport changes so late query responses cannot win."""
    map_id = f"{map_kind}-map"
    request_id = f"{map_kind}-combined-gcp-request"
    app.clientside_callback(
        """
        function(bounds, zoom, records, selectedId, collectionActive, previous) {
            if (!bounds) return window.dash_clientside.no_update;
            const oldId = Number((previous && previous.request_id) || 0);
            const zoomValue = Number(zoom);
            return {
                request_id: oldId + 1,
                bounds: bounds,
                zoom: Number.isFinite(zoomValue) ? zoomValue : 10
            };
        }
        """,
        Output(request_id, "data"),
        Input(map_id, "bounds"),
        Input(map_id, "zoom"),
        Input("gcp-records", "data"),
        Input("gcp-selected-id", "data"),
        Input("gcp-collection-active", "data"),
        State(request_id, "data"),
        prevent_initial_call=False,
    )


def _register_combined_view(app, store: SharedGCPStore, map_kind: str) -> None:
    map_label = "Reference map" if map_kind == "reference" else "Historical map"
    request_store = f"{map_kind}-combined-gcp-request"
    response_store = f"shared-gcp-{map_kind}-response"
    geojson_id = f"{map_kind}-combined-gcp-geojson"

    @app.callback(
        Output(response_store, "data"),
        Input(request_store, "data"),
        State("gcp-records", "data"),
        State("gcp-selected-id", "data"),
        State("gcp-collection-active", "data"),
        prevent_initial_call=True,
    )
    def query_combined_viewport(request, own_records, selected_id, collection_active):
        if not request:
            return no_update
        try:
            request_id = int(request.get("request_id"))
        except (TypeError, ValueError):
            return no_update

        if not current_user.is_authenticated or getattr(current_user, "role", None) != "student":
            return {
                "request_id": request_id,
                "geojson": _EMPTY_FC,
                "hideout": {"selected_gcp_id": None, "collection_active": False},
                "interactive": False,
                "zoom_to_bounds_on_click": False,
                "status": "The unified GCP layer is available in the student workspace.",
            }

        bbox = _bounds_to_bbox(request.get("bounds"))
        if bbox is None:
            return {
                "request_id": request_id,
                "keep_previous": True,
                "status": f"{map_label} bounds are not ready; the last complete GCP layer is retained.",
            }

        try:
            peer_points = store.list_points_for_student(
                student_id=int(current_user.get_id()),
                map_kind=map_kind,
                bounds=bbox,
            )
            geojson = build_combined_gcp_geojson(own_records or [], peer_points, map_kind)
            own_count = sum(
                1 for feature in geojson["features"]
                if (feature.get("properties") or {}).get("ownership") == "mine"
            )
            peer_count = sum(
                1 for feature in geojson["features"]
                if (feature.get("properties") or {}).get("ownership") == "other"
            )
            active = bool(collection_active)
            selected = str(selected_id) if selected_id not in (None, "") else None
            return {
                "request_id": request_id,
                "geojson": geojson,
                "hideout": {
                    "selected_gcp_id": selected,
                    "collection_active": active,
                },
                "interactive": not active,
                "zoom_to_bounds_on_click": not active,
                "status": (
                    f"{own_count:,} of your GCPs and {peer_count:,} anonymous GCPs from other "
                    f"contributors are included for the {map_label.lower()}. They share one cluster; "
                    "individual points from other contributors are view-only."
                ),
            }
        except Exception:
            current_app.logger.exception("Unified GCP viewport query failed for %s.", map_kind)
            return {
                "request_id": request_id,
                "keep_previous": True,
                "status": f"{map_label} GCPs could not be refreshed; the previous complete layer is retained.",
            }

    # Only the newest response may update the feature collection. An older
    # viewport response cannot replace the current points after a quick pan/zoom.
    app.clientside_callback(
        """
        function(response, latestRequest) {
            const noUpdate = window.dash_clientside.no_update;
            if (!response || !latestRequest ||
                Number(response.request_id) !== Number(latestRequest.request_id)) {
                return [noUpdate, noUpdate, noUpdate, noUpdate];
            }
            if (response.keep_previous) {
                return [noUpdate, noUpdate, noUpdate, noUpdate];
            }
            return [
                response.geojson || {type: "FeatureCollection", features: []},
                response.hideout || {selected_gcp_id: null, collection_active: false},
                response.interactive !== false,
                response.zoom_to_bounds_on_click !== false
            ];
        }
        """,
        [
            Output(geojson_id, "data"),
            Output(geojson_id, "hideout"),
            Output(geojson_id, "interactive"),
            Output(geojson_id, "zoomToBoundsOnClick"),
        ],
        Input(response_store, "data"),
        State(request_store, "data"),
        prevent_initial_call=True,
    )


def register_shared_gcp_callbacks(app, store: SharedGCPStore, layer_store=None):
    """Register one combined own+peer cluster loader for each synchronized map."""
    # Kept for compatibility with app1.py versions that pass a layer store.
    del layer_store
    for map_kind in ("reference", "historical"):
        _viewport_request_client_callback(app, map_kind)
        _register_combined_view(app, store, map_kind)
