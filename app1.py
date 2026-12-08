from __future__ import annotations

import atexit

from dash import Dash
from flask import has_request_context
from flask_login import current_user
from flask_wtf.csrf import generate_csrf

from auth import init_auth
from auth.store import AuthStore
from admin.dashboard import mount_admin_dashboard
from callbacks.export import register_student_export_callbacks
from callbacks.gcp import register_gcp_callbacks
from callbacks.shared_gcp import register_shared_gcp_callbacks
from callbacks.gcp_context import register_gcp_context_callbacks
from callbacks.navigation import register_navigation_callbacks
from callbacks.opacity import register_opacity_callbacks
from callbacks.raster import (
    register_raster_callbacks,
    register_raster_routes,
)
from callbacks.student_coverage import register_student_coverage_callbacks
from maps.student_coverage import install_student_coverage_overlays
from database.db import close_db_pool, get_db_pool
from maps.map_views import (
    create_historical_map,
    create_reference_map,
)
from models.gcp import gcp_table_row
from storage.gcp_context_store import GCPContextCategoryStore
from storage.semantic_gcp_store import SemanticGCPStore
from storage.shared_gcp_store import SharedGCPStore
from storage.layer_store import PostgresLayerStore
from services.runtime_settings import get_runtime_setting
from ui.controls import create_app_layout
from config import APP_DEBUG, APP_HOST, APP_PORT, SECRET_KEY, RASTER_SIGNING_KEY


# =========================================================
# APPLICATION
# =========================================================

app = Dash(
    __name__,
    title="Historical Map GCP Collection",
    suppress_callback_exceptions=True,
)


# =========================================================
# POSTGRESQL STORAGE
# =========================================================

# Authentication does not exist yet, so config.yaml supplies one development
# user ID. Later the authentication/session layer will provide the current
# user's ID without changing the storage interfaces.
db_pool = get_db_pool()
auth_store = AuthStore(db_pool)
init_auth(
    app.server,
    auth_store,
    secret_key=SECRET_KEY,
    raster_signing_key=RASTER_SIGNING_KEY,
)

context_store = GCPContextCategoryStore(db_pool)
app.server.extensions["gcp_context_store"] = context_store
gcp_store = SemanticGCPStore(db_pool)
reference_layer_store = PostgresLayerStore(db_pool)
historical_layer_store = PostgresLayerStore(db_pool)
shared_gcp_store = SharedGCPStore(db_pool)

# Initial rows are resolved per request in serve_layout(), after the
# authenticated user is known. Never cache one student's GCPs globally.
initial_gcp_records = []
initial_gcp_rows = []

atexit.register(close_db_pool)


# =========================================================
# MAPS + PAGE LAYOUT
# =========================================================


def serve_layout():
    student_coverage_layers = []
    student_coverage_geojson = {}
    # Dash may evaluate the layout once at startup without a request.
    # Only read Flask-Login/session state inside a request context.
    if has_request_context() and current_user.is_authenticated:
        auth_username = current_user.username
        auth_role = current_user.role
        csrf_token = generate_csrf()
    else:
        auth_username = None
        auth_role = None
        csrf_token = ""

    # Load personal GCPs at request time. Admins use the separate
    # administration interface, not the student GCP page.
    initial_gcp_records = []
    if (
        has_request_context()
        and current_user.is_authenticated
        and auth_role == "student"
    ):
        initial_gcp_records = gcp_store.list_for_student(
            int(current_user.get_id())
        )
        assignment_store = app.server.extensions.get("gcp_coverage_assignment_store")
        if assignment_store is not None:
            student_id = int(current_user.get_id())
            student_coverage_layers = assignment_store.list_student_layers(student_id)
            for assigned_layer in student_coverage_layers:
                layer_id = str(assigned_layer["coverage_layer_id"])
                try:
                    preload = assignment_store.list_student_geojson(
                        student_id=student_id,
                        layer_id=layer_id,
                    )
                    if not preload.get("too_many_features"):
                        student_coverage_geojson[layer_id] = preload["geojson"]
                    else:
                        app.server.logger.warning(
                            "Assigned coverage layer %s has too many polygons for first-render preload; viewport loading will be used.",
                            layer_id,
                        )
                except Exception:
                    app.server.logger.exception(
                        "Could not preload assigned coverage layer %s for the initial map render.",
                        layer_id,
                    )
    initial_gcp_rows = [
        gcp_table_row(record)
        for record in initial_gcp_records
    ]

    basemap_provider = get_runtime_setting("basemap_provider", "carto")
    reference_map = create_reference_map(basemap_provider)
    historical_map = create_historical_map(basemap_provider)
    install_student_coverage_overlays(reference_map, student_coverage_layers, "reference", geojson_by_layer=student_coverage_geojson)
    install_student_coverage_overlays(historical_map, student_coverage_layers, "historical", geojson_by_layer=student_coverage_geojson)
    return create_app_layout(
        reference_map=reference_map,
        historical_map=historical_map,
        initial_records=initial_gcp_records,
        initial_rows=initial_gcp_rows,
        auth_username=auth_username,
        auth_role=auth_role,
        csrf_token=csrf_token,
        context_categories=context_store.list_active() if auth_role == "student" else [],
        student_coverage_layers=student_coverage_layers,
        student_coverage_geojson=student_coverage_geojson,
    )


app.layout = serve_layout


# =========================================================
# ROUTES + CALLBACKS
# =========================================================

register_raster_routes(app)

register_raster_callbacks(app)

register_navigation_callbacks(app)
register_opacity_callbacks(app)
register_gcp_callbacks(app, gcp_store)
register_gcp_context_callbacks(app, gcp_store, context_store)
register_shared_gcp_callbacks(app, shared_gcp_store, reference_layer_store)

register_student_export_callbacks(app, gcp_store)

admin_dash_app = mount_admin_dashboard(
    server=app.server,
    gcp_store=gcp_store,
    layer_store=reference_layer_store,
    auth_store=auth_store,
)

# The Coverage dashboard creates this store on the shared Flask server.
# Register student viewport callbacks only after that extension exists.
coverage_assignment_store = app.server.extensions.get("gcp_coverage_assignment_store")
if coverage_assignment_store is not None:
    register_student_coverage_callbacks(app, coverage_assignment_store)


# =========================================================
# WSGI ENTRY POINT
# =========================================================

server = app.server


# =========================================================
# RUN
# =========================================================

if __name__ == "__main__":
    # Keep the default development workflow on localhost. Set APP_ENV,
    # APP_DEBUG, APP_HOST and APP_PORT explicitly for other environments.
    app.run(
        host=APP_HOST,
        port=APP_PORT,
        debug=APP_DEBUG,
        dev_tools_ui=False,
    )
