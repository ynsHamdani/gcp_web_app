from __future__ import annotations

"""Authentication, role separation and server-side session revocation."""

import os
from datetime import timedelta
from urllib.parse import urlparse

from flask import Response, abort, jsonify, redirect, request, session, url_for
from sqlalchemy.exc import OperationalError
from flask_login import LoginManager, current_user, logout_user

from auth.routes import create_auth_blueprint
from auth.permissions import ALL_ROLES, is_admin_role, is_super_admin_role
from config import APP_ENV
from services.runtime_settings import dash_request_max_content_length


def init_auth(server, user_store, *, secret_key: str, raster_signing_key: str | None = None) -> LoginManager:
    if not secret_key or len(secret_key) < 32 or secret_key.startswith("replace_with_"):
        raise RuntimeError("GCP_SECRET_KEY must contain at least 32 random characters.")
    if raster_signing_key is not None and (
        len(raster_signing_key) < 32 or raster_signing_key.startswith("replace_with_")
    ):
        raise RuntimeError("RASTER_SIGNING_KEY must be a separate random secret of at least 32 characters.")
    if raster_signing_key is not None and raster_signing_key == secret_key:
        raise RuntimeError("GCP_SECRET_KEY and RASTER_SIGNING_KEY must be different secrets.")

    secure_default = APP_ENV == "production"
    secure_value = os.getenv("SESSION_COOKIE_SECURE")
    secure_cookie = (
        secure_default if secure_value is None
        else secure_value.strip().lower() in {"1", "true", "yes", "on"}
    )
    if APP_ENV == "production" and not secure_cookie:
        raise RuntimeError("SESSION_COOKIE_SECURE must be true when APP_ENV=production (HTTPS required).")
    server.config.update(
        SECRET_KEY=secret_key,
        SESSION_COOKIE_HTTPONLY=True,
        SESSION_COOKIE_SAMESITE="Lax",
        SESSION_COOKIE_SECURE=secure_cookie,
        SESSION_COOKIE_NAME="gcp_session",
        REMEMBER_COOKIE_HTTPONLY=True,
        REMEMBER_COOKIE_SAMESITE="Lax",
        REMEMBER_COOKIE_SECURE=secure_cookie,
        REMEMBER_COOKIE_DURATION=timedelta(days=30),
        PERMANENT_SESSION_LIFETIME=timedelta(days=30),
        SESSION_REFRESH_EACH_REQUEST=False,
        MAX_CONTENT_LENGTH=258 * 1024 * 1024,
    )

    # The database migration is required for production AuthStore instances.
    # Lightweight fake stores used by unit tests can omit .pool/session methods.
    settings_store = None
    pool = getattr(user_store, "pool", None)
    if pool is not None:
        from storage.settings_store import PostgresSettingsStore
        settings_store = PostgresSettingsStore(pool)
        try:
            settings = settings_store.get_settings()
            server.extensions["gcp_settings_store"] = settings_store
            server.config["MAX_CONTENT_LENGTH"] = dash_request_max_content_length(
                int(settings.get("max_upload_size_mb", 256))
            )
        except Exception:
            server.logger.exception("Could not initialize database-backed authentication settings.")
            raise RuntimeError(
                "The application database is temporarily unavailable or required migration 003 is missing. "
                "Check connectivity and verify migrations/003_admin_production_up.sql before restarting."
            ) from None

    session_store_enabled = callable(getattr(user_store, "touch_session", None))

    login_manager = LoginManager()
    login_manager.login_view = "auth.login"
    login_manager.session_protection = "strong"
    login_manager.init_app(server)

    @login_manager.user_loader
    def load_user(user_id: str):
        return user_store.get_by_id(user_id)

    from auth.login_throttle import LoginThrottle
    server.extensions["gcp_login_throttle"] = LoginThrottle()
    server.register_blueprint(
        create_auth_blueprint(user_store, server.extensions["gcp_login_throttle"])
    )

    @server.before_request
    def require_authentication_and_role():
        endpoint = request.endpoint or ""

        # TiTiler fetches short-lived, signed raster capabilities directly.
        if request.path.startswith("/raster/"):
            return None

        # Refresh the HTTP body cap from PostgreSQL before Dash parses upload
        # POSTs. This also keeps multiple application workers consistent after
        # an administrator changes the upload-size setting.
        if settings_store is not None and request.method == "POST" and "/_dash" in request.path:
            try:
                configured_mb = int(settings_store.get_value("max_upload_size_mb", 256))
                server.config["MAX_CONTENT_LENGTH"] = dash_request_max_content_length(configured_mb)
            except Exception:
                server.logger.exception("Could not load upload-size configuration.")
                abort(503, description="A required service is temporarily unavailable. Check your connection and try again.")

        # Validate every authenticated browser request, including admin Dash
        # callback endpoints. This makes session revocation effective on the
        # next request after password reset or account deactivation.
        if current_user.is_authenticated and session_store_enabled:
            session_id = session.get("gcp_session_id")
            if not session_id or not user_store.touch_session(session_id, int(current_user.get_id())):
                logout_user()
                session.clear()
                # Preserve Flask-Login's remember-cookie deletion marker after
                # clearing the signed session data.
                session["_remember"] = "clear"
                if request.method == "GET":
                    return redirect(url_for("auth.login", next=request.path))
                abort(401)

        if endpoint.startswith("auth."):
            return None

        is_admin_path = request.path == "/admin" or request.path.startswith("/admin/")
        is_super_admin_path = request.path == "/super-admin" or request.path.startswith("/super-admin/")
        if not current_user.is_authenticated:
            if request.method == "GET" and (request.path == "/" or is_admin_path or is_super_admin_path):
                target = "/super-admin/" if is_super_admin_path else ("/admin/" if is_admin_path else "/")
                return redirect(url_for("auth.login", next=target))
            abort(401)

        role = getattr(current_user, "role", None)
        if role not in ALL_ROLES:
            abort(403)
        if role == "student" and (is_admin_path or is_super_admin_path):
            abort(403)
        if is_super_admin_path and not is_super_admin_role(role):
            abort(403)
        # Super Admin is an administrator for access to existing Admin
        # workspaces, but the application root should open the privileged
        # console rather than silently landing in the ordinary Admin view.
        if is_super_admin_role(role):
            if request.path == "/" and request.method == "GET":
                return redirect("/super-admin/")
        elif role == "admin":
            if request.path == "/" and request.method == "GET":
                return redirect("/admin/")

        if is_admin_role(role) and request.path.startswith(("/_dash", "/assets/")):
            abort(403)

        # A temporary password grants access only to the password-change page
        # until the user chooses a new password.
        if getattr(current_user, "must_change_password", False):
            if endpoint not in {"auth.change_password", "auth.logout"}:
                return redirect(url_for("auth.change_password"))

        is_dash_request = "/_dash" in request.path
        if request.method == "POST" and is_dash_request:
            origin = request.headers.get("Origin")
            referer = request.headers.get("Referer")
            source = origin or referer
            if not source or urlparse(source).netloc != request.host:
                abort(403, description="Cross-origin Dash POST rejected.")
        return None

    @server.after_request
    def add_security_headers(response):
        response.headers.setdefault("X-Content-Type-Options", "nosniff")
        response.headers.setdefault("Referrer-Policy", "strict-origin-when-cross-origin")
        response.headers.setdefault("X-Frame-Options", "SAMEORIGIN")
        # Authenticated Dash pages/callbacks and signed raster capabilities may
        # contain user-specific or otherwise sensitive data. Do not let browser
        # or intermediary caches retain those responses after logout/expiry.
        is_signed_raster = request.path.startswith("/raster/")
        is_auth_page = request.path in {"/login", "/change-password", "/logout"}
        is_admin_page = request.path == "/admin" or request.path.startswith("/admin/")
        is_dash_endpoint = "/_dash" in request.path
        is_static_asset = request.path.startswith("/assets/")
        # Do not dereference current_user while finalizing a response. Flask-Login's
        # user_loader performs a database query; if PostgreSQL is unreachable,
        # that second lookup can mask the original exception and expose a traceback.
        # Conservatively mark every dynamic response private; only static assets
        # are eligible for normal browser/proxy caching.
        is_private_content = (
            not is_static_asset
            or is_signed_raster or is_auth_page or is_admin_page or is_dash_endpoint
        )
        if is_private_content:
            response.headers["Cache-Control"] = "private, no-store, no-cache, max-age=0, must-revalidate"
            response.headers["Pragma"] = "no-cache"
            response.headers["Expires"] = "0"
            vary_values = {
                value.strip()
                for value in response.headers.get("Vary", "").split(",")
                if value.strip()
            }
            vary_values.add("Cookie")
            response.headers["Vary"] = ", ".join(sorted(vary_values))
        return response


    @server.errorhandler(OperationalError)
    def handle_database_operational_error(error):
        """Return a generic 503 for database outages; retain details only in logs."""
        server.logger.error(
            "Database operation failed while serving %s %s.",
            request.method,
            request.path,
            exc_info=(type(error), error, error.__traceback__),
        )
        public_message = (
            "The application database is temporarily unreachable. "
            "Check your internet connection and try again."
        )
        if "/_dash" in request.path:
            response = jsonify({
                "error": "service_unavailable",
                "message": public_message,
            })
            response.status_code = 503
        else:
            response = Response(
                "<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\">"
                "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">"
                "<title>Service temporarily unavailable</title></head><body>"
                "<main><h1>Service temporarily unavailable</h1><p>"
                + public_message
                + "</p></main></body></html>",
                status=503,
                content_type="text/html; charset=utf-8",
            )
        response.headers["Retry-After"] = "30"
        return response

    return login_manager
