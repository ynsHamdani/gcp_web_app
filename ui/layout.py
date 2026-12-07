from __future__ import annotations

import dash_ag_grid as dag
from dash import dcc, html

from ui.gcp_context_components import create_student_context_modal


def create_map_panel(title: str, subtitle: str, upload_id: str, upload_label: str, opacity_id: str, map_component, status_id: str):
    """Create one complete map panel."""
    return html.Div(
        className="map-panel",
        children=[
            html.Div(
                className="map-panel-header",
                children=[
                    html.Div(
                        children=[
                            html.Div(title, className="map-panel-title"),
                            html.Div(subtitle, className="map-panel-subtitle"),
                        ],
                    ),
                    dcc.Upload(
                        id=upload_id,
                        children=html.Button(upload_label, className="upload-button"),
                        multiple=False,
                        accept=".tif,.tiff",
                    ),
                ],
            ),
            html.Div(className="map-panel-status", children=[html.Div(id=status_id, className="upload-status")]),
            html.Div(
                className="map-panel-opacity",
                children=[
                    html.Label("Opacity", htmlFor=opacity_id, className="opacity-label"),
                    dcc.Slider(
                        id=opacity_id, min=0, max=100, step=1, value=100,
                        marks={0: "0", 50: "50", 100: "100"},
                        tooltip={"placement": "bottom", "always_visible": False},
                    ),
                ],
            ),
            html.Div(className="map-container", children=map_component),
        ],
    )


def create_gcp_controls():
    """Create controls for GCP collection and deletion."""
    primary_button_style = {
        "padding": "7px 12px", "borderRadius": "5px", "border": "none",
        "background": "#2563eb", "color": "#ffffff", "cursor": "pointer", "fontSize": "12px",
    }
    secondary_button_style = {
        "padding": "7px 12px", "borderRadius": "5px", "border": "1px solid #d1d5db",
        "background": "#ffffff", "color": "#374151", "cursor": "pointer", "fontSize": "12px",
    }
    delete_button_style = {**secondary_button_style, "color": "#b91c1c", "border": "1px solid #fca5a5"}
    return html.Div(
        className="bottom-controls",
        children=[
            html.Div(
                children=[
                    html.Div("GCP COLLECTION", className="gcp-title"),
                    html.Div(
                        id="gcp-status", className="gcp-status",
                        children="GCP collection inactive — click Add GCP to start.",
                    ),
                ],
            ),
            html.Div(
                className="gcp-buttons",
                children=[
                    html.Button("Add GCP", id="add-gcp-button", n_clicks=0, className="primary-button", style=primary_button_style),
                    html.Button("Confirm GCP", id="confirm-gcp-button", n_clicks=0, disabled=True, className="primary-button", style=primary_button_style),
                    html.Button("Cancel", id="cancel-gcp-button", n_clicks=0, disabled=True, className="secondary-button", style=secondary_button_style),
                    html.Button("Delete GCP", id="delete-gcp-button", n_clicks=0, disabled=True, className="secondary-button", style=delete_button_style),
                ],
            ),
        ],
    )


def create_gcp_table(initial_rows=None):
    """Create the confirmed-GCP table with multi-row export selection."""
    return dag.AgGrid(
        id="gcp-table",
        rowData=initial_rows or [],
        columnDefs=[
            {"field": "gcp_id", "headerName": "GCP"},
            {"field": "reference_layer_name", "headerName": "Reference map", "minWidth": 150, "tooltipField": "reference_layer_name"},
            {"field": "historical_layer_name", "headerName": "Historical map", "minWidth": 150, "tooltipField": "historical_layer_name"},
            {"field": "reference", "headerName": "Reference"},
            {"field": "historical", "headerName": "Historical"},
            {"field": "offset", "headerName": "Offset"},
            {"field": "context_category", "headerName": "Context"},
            {"field": "context_remark", "headerName": "Context remark"},
            {"field": "recorded_at", "headerName": "Timestamp"},
        ],
        defaultColDef={"sortable": True, "filter": True, "resizable": True},
        dashGridOptions={
            "animateRows": False,
            "rowHeight": 26,
            "headerHeight": 28,
            "rowSelection": {"mode": "multiRow", "checkboxes": True, "headerCheckbox": True, "enableClickSelection": True},
        },
        style={"height": "100%", "width": "100%", "minHeight": "0"},
    )


def create_layout(reference_map, historical_map, initial_rows=None, auth_username=None, auth_role=None, csrf_token=None, context_categories=None, student_coverage_layers=None, student_coverage_geojson=None):
    """Build the main student page with a one-click GCP records refresh."""
    gcp_table = create_gcp_table(initial_rows=initial_rows)
    return html.Div(
        className="app-container",
        children=[
            html.Div(
                className="app-header",
                children=[
                    html.Div(
                        children=[
                            html.Div("Historical Map GCP Collection", className="app-title"),
                            html.Div("Reference ↔ Historical map alignment", className="app-subtitle"),
                        ],
                    ),
                    html.Div(
                        (
                            [
                                html.Span(
                                    f"{auth_username} · {str(auth_role or '').title()}",
                                    style={"fontSize": "12px", "fontWeight": "600", "marginRight": "12px"},
                                ),
                                html.Form(
                                    action="/logout", method="post",
                                    children=[
                                        dcc.Input(type="hidden", name="csrf_token", value=csrf_token or ""),
                                        html.Button("Log out", type="submit", className="secondary-button", style={"padding": "6px 10px", "cursor": "pointer"}),
                                    ],
                                    style={"display": "inline"},
                                ),
                            ] if auth_username else "Prototype"
                        ),
                        className="auth-session-controls" if auth_username else "prototype-badge",
                        style={"display": "flex", "alignItems": "center", "gap": "10px"},
                    ),
                ],
            ),
            html.Div(
                className="maps-area",
                children=[
                    create_map_panel("REFERENCE MAP", "Orthophoto / web map / reference raster", "reference-upload", "+ Add Reference Layer", "reference-opacity", reference_map, "reference-upload-status"),
                    create_map_panel("HISTORICAL MAP", "Historical GeoTIFF / COG", "historical-upload", "+ Upload Historical TIFF", "historical-opacity", historical_map, "historical-upload-status"),
                ],
            ),
            html.Div(
                id="student-coverage-status",
                children=[
                    html.Div(id="student-reference-coverage-status"),
                    html.Div(id="student-historical-coverage-status"),
                ],
                style={"display": "none"},
            ),
            create_gcp_controls(),
            html.Div(
                className="table-section",
                children=[
                    html.Div(
                        style={"display": "flex", "alignItems": "center", "justifyContent": "space-between", "gap": "8px", "marginBottom": "7px"},
                        children=[
                            html.Div("CONTROL POINTS", className="table-title"),
                            html.Div(
                                className="student-table-actions",
                                children=[
                                    html.Button("Export selected / all GCPs (CSV)", id="student-export-gcps", n_clicks=0, className="secondary-button"),
                                    html.Button(
                                        "Refresh records",
                                        id="refresh-gcp-button",
                                        n_clicks=0,
                                        className="secondary-button",
                                        style={"padding": "6px 11px", "fontSize": "12px", "cursor": "pointer"},
                                    ),
                                    dcc.Download(id="student-gcp-download"),
                                ],
                            ),
                        ],
                    ),
                    gcp_table,
                ],
            ),
            # Per-map viewport sequence stores. Responses from old zoom/pan
            # requests are ignored so they cannot overwrite a newer view.
            dcc.Store(id="reference-viewport-request", data=None),
            dcc.Store(id="historical-viewport-request", data=None),
            dcc.Store(id="reference-combined-gcp-request", data=None),
            dcc.Store(id="historical-combined-gcp-request", data=None),
            dcc.Store(id="shared-gcp-reference-response", data=None),
            dcc.Store(id="shared-gcp-historical-response", data=None),
            dcc.Store(id="student-coverage-reference-response", data=None),
            dcc.Store(id="student-coverage-historical-response", data=None),
            dcc.Store(id="student-coverage-layer-registry", data=student_coverage_layers or []),
            dcc.Store(id="student-coverage-geojson-registry", data=student_coverage_geojson or {}),
            dcc.Store(id="reference-coverage-request", data=None),
            dcc.Store(id="reference-coverage-response", data=None),
            dcc.Store(id="historical-coverage-request", data=None),
            dcc.Store(id="historical-coverage-response", data=None),
            dcc.Store(id="gcp-pending", data=None),
            dcc.Store(id="gcp-records", data=initial_rows or []),
            dcc.Store(id="gcp-selected-id", data=None),
            dcc.Store(id="gcp-drag-event", data=None),
            dcc.Store(id="gcp-collection-active", data=False),
            create_student_context_modal(context_categories),
        ],
    )
