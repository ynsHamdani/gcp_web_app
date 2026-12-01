from __future__ import annotations

from dash import Input, Output, State, dcc, no_update
from flask import abort
from flask_login import current_user

from services.gcp_export import build_gcp_csv, filter_gcp_export_records


def register_student_export_callbacks(app, gcp_store) -> None:
    """Export the selected personal GCPs, or all personal GCPs when none are selected."""

    @app.callback(
        Output("student-gcp-download", "data"),
        Input("student-export-gcps", "n_clicks"),
        State("gcp-table", "selectedRows"),
        prevent_initial_call=True,
    )
    def export_my_gcps(n_clicks, selected_rows):
        if not n_clicks:
            return no_update
        if not current_user.is_authenticated or getattr(current_user, "role", None) != "student":
            abort(403)

        # Always start from the authenticated student's server-side records.
        # The browser supplies only selected GCP identifiers, never CSV data.
        records = gcp_store.list_for_student(int(current_user.get_id()))
        export_records, selection_applied = filter_gcp_export_records(records, selected_rows)
        filename = "my_gcps_selected.csv" if selection_applied else "my_gcps.csv"
        return dcc.send_bytes(build_gcp_csv(export_records), filename)
