from __future__ import annotations

import logging

from dash import ALL, Input, Output, State, no_update
from flask import abort, current_app
from flask_login import current_user

from services.coverage_assignment import leaflet_bounds_to_dict

_LOG = logging.getLogger(__name__)


def _require_student_id() -> int:
    if not current_user.is_authenticated or getattr(current_user, "role", None) != "student":
        abort(403)
    return int(current_user.get_id())


def _keep_previous_response(request_id: int, status: str) -> dict:
    """Signal the browser to retain the last complete assigned-polygon layer set."""
    return {
        "request_id": request_id,
        "keep_previous": True,
        "status": status,
    }


def _register_coverage_request_callback(app, map_kind: str) -> None:
    """Version viewport changes so a late query cannot replace a newer map view."""
    map_id = f"{map_kind}-map"
    request_store = f"{map_kind}-coverage-request"
    app.clientside_callback(
        """
        function(bounds, zoom, registry, previous) {
            if (!bounds || !Array.isArray(registry) || registry.length === 0) {
                return window.dash_clientside.no_update;
            }
            const oldId = Number((previous && previous.request_id) || 0);
            const zoomValue = Number(zoom);
            return {
                request_id: oldId + 1,
                bounds: bounds,
                zoom: Number.isFinite(zoomValue) ? zoomValue : 10
            };
        }
        """,
        Output(request_store, "data"),
        Input(map_id, "bounds"),
        Input(map_id, "zoom"),
        Input("student-coverage-layer-registry", "data"),
        State(request_store, "data"),
        prevent_initial_call=False,
    )


def _register_coverage_view(app, assignment_store, map_kind: str) -> None:
    """Query one viewport and apply only its latest complete response."""
    map_label = "reference" if map_kind == "reference" else "historical"
    request_store = f"{map_kind}-coverage-request"
    response_store = f"{map_kind}-coverage-response"
    status_id = f"student-{map_kind}-coverage-status"
    geojson_pattern = {
        "type": "student-coverage-geojson",
        "map": map_kind,
        "layer_id": ALL,
    }

    @app.callback(
        Output(response_store, "data"),
        Input(request_store, "data"),
        State("student-coverage-layer-registry", "data"),
        prevent_initial_call=True,
    )
    def query_assigned_viewport(request, registry):
        if not request:
            return no_update
        try:
            request_id = int(request.get("request_id"))
        except (TypeError, ValueError, AttributeError):
            return no_update

        student_id = _require_student_id()
        registry = registry or []
        if not registry:
            return {
                "request_id": request_id,
                "geojson": [],
                "status": "",
            }

        try:
            normalized = leaflet_bounds_to_dict(request.get("bounds"))
        except (TypeError, ValueError, KeyError, IndexError, OverflowError):
            return _keep_previous_response(
                request_id,
                "Map viewport is not ready; the previous complete layer set is retained.",
            )

        try:
            output = []
            shown = 0
            for item in registry:
                result = assignment_store.query_student_geojson(
                    student_id=student_id,
                    layer_id=item["coverage_layer_id"],
                    bounds=normalized,
                    zoom=request.get("zoom", 10),
                )
                if result.get("too_many_features"):
                    return _keep_previous_response(
                        request_id,
                        "Zoom in to display assigned polygons; the previous complete layer set is retained.",
                    )
                output.append(result["geojson"])
                shown += int(result.get("feature_count_in_view", 0))

            return {
                "request_id": request_id,
                "geojson": output,
                "status": f"Showing {shown:,} assigned polygon(s) in the {map_label} map view.",
            }
        except Exception:
            logger = getattr(current_app, "logger", _LOG)
            logger.exception("Student assigned-coverage viewport query failed (%s map).", map_kind)
            return _keep_previous_response(
                request_id,
                "Assigned work areas are temporarily unavailable. The previous complete layer set is retained.",
            )

    # The browser applies a response only if it still belongs to the newest
    # viewport request. An older response is ignored after a faster pan/zoom.
    app.clientside_callback(
        """
        function(response, latestRequest, registry) {
            const noUpdate = window.dash_clientside.no_update;
            const layerCount = Array.isArray(registry) ? registry.length : 0;
            const keepCurrent = Array.from({length: layerCount}, () => noUpdate);
            if (!response || !latestRequest ||
                Number(response.request_id) !== Number(latestRequest.request_id)) {
                return [keepCurrent, noUpdate];
            }
            if (response.keep_previous) {
                return [keepCurrent,
                    response.status || "The previous complete layer set is retained."];
            }
            return [
                Array.isArray(response.geojson) ? response.geojson : [],
                response.status || ""
            ];
        }
        """,
        [
            Output(geojson_pattern, "data"),
            Output(status_id, "children"),
        ],
        Input(response_store, "data"),
        State(request_store, "data"),
        State("student-coverage-layer-registry", "data"),
        prevent_initial_call=True,
    )


def register_student_coverage_callbacks(app, assignment_store) -> None:
    """Register race-safe viewport loading for assigned polygons on both maps."""
    for map_kind in ("reference", "historical"):
        _register_coverage_request_callback(app, map_kind)
        _register_coverage_view(app, assignment_store, map_kind)
