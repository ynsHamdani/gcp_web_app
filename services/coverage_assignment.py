from __future__ import annotations

"""Small helpers for spatial assignment and scale-aware viewport display."""

import math
from typing import Any


WEB_MERCATOR_METERS_PER_PIXEL_AT_ZOOM_0 = 156543.03392804097


def classify_match_count(match_count: int) -> tuple[str, str | None]:
    """Return the two-class assignment result and its non-unique reason."""
    count = int(match_count)
    if count < 0:
        raise ValueError("match_count cannot be negative.")
    if count == 1:
        return "ASSIGNED_UNIQUE", None
    if count == 0:
        return "NOT_UNIQUE", "UNCOVERED"
    return "NOT_UNIQUE", "MULTIPLE_MATCHES"


def leaflet_bounds_to_dict(bounds: Any) -> dict[str, float]:
    """Normalize Dash Leaflet's [[south, west], [north, east]] bounds."""
    if isinstance(bounds, dict):
        if {"west", "south", "east", "north"}.issubset(bounds):
            values = {key: float(bounds[key]) for key in ("west", "south", "east", "north")}
        else:
            raise ValueError("The map viewport bounds are incomplete.")
    elif isinstance(bounds, (list, tuple)) and len(bounds) == 2:
        lower, upper = bounds
        if not isinstance(lower, (list, tuple)) or not isinstance(upper, (list, tuple)) or len(lower) < 2 or len(upper) < 2:
            raise ValueError("The map viewport bounds are incomplete.")
        values = {"south": float(lower[0]), "west": float(lower[1]), "north": float(upper[0]), "east": float(upper[1])}
    else:
        raise ValueError("The map viewport bounds are unavailable. Pan or zoom the map and try again.")

    if not all(math.isfinite(value) for value in values.values()):
        raise ValueError("The map viewport bounds must be finite numbers.")
    if not (-180 <= values["west"] < values["east"] <= 180):
        raise ValueError("The map viewport longitude range is invalid.")
    if not (-90 <= values["south"] < values["north"] <= 90):
        raise ValueError("The map viewport latitude range is invalid.")
    return values


def viewport_simplification_tolerance(bounds: dict[str, float], zoom: float) -> float:
    """Return a topology-preserving polygon tolerance close to half a screen pixel.

    This changes geometry detail with scale, not feature membership. The
    viewport query still returns every assigned feature it intersects.
    """
    try:
        west = float(bounds["west"])
        east = float(bounds["east"])
        south = float(bounds["south"])
        north = float(bounds["north"])
        zoom_value = float(zoom)
    except (KeyError, TypeError, ValueError, OverflowError) as exc:
        raise ValueError("Viewport bounds and zoom must be numeric.") from exc

    if not all(math.isfinite(value) for value in (west, east, south, north, zoom_value)):
        raise ValueError("Viewport bounds and zoom must be finite.")
    if not (-180.0 <= west < east <= 180.0):
        raise ValueError("Viewport longitude bounds are invalid.")
    if not (-90.0 <= south < north <= 90.0):
        raise ValueError("Viewport latitude bounds are invalid.")

    zoom_value = min(24.0, max(0.0, zoom_value))
    center_latitude = min(85.05112878, max(-85.05112878, (south + north) / 2.0))
    meters_per_pixel = (
        WEB_MERCATOR_METERS_PER_PIXEL_AT_ZOOM_0
        * math.cos(math.radians(center_latitude))
        / (2.0 ** zoom_value)
    )
    # Half a pixel avoids transferring sub-pixel vertices at overview scales,
    # while keeping a conservative floor at high zoom.
    return min(2500.0, max(0.05, meters_per_pixel * 0.5))


def context_breakdown_label(value: Any) -> str:
    """Render a JSON context-count object as compact, stable table text."""
    if not value:
        return "—"
    if isinstance(value, str):
        import json
        value = json.loads(value)
    return "; ".join(f"{label}: {count}" for label, count in sorted(value.items(), key=lambda pair: str(pair[0]).casefold()))
