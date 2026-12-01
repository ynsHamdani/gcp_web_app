from __future__ import annotations

"""Build one clustered GeoJSON collection for personal and shared GCPs."""

import math

from maps.student_gcp import build_student_gcp_geojson


def build_shared_gcp_geojson(clusters: list[dict] | None) -> dict:
    """Legacy helper retained for compatibility with older callers.

    The student workspace no longer renders this collection separately; the
    active callback uses :func:`build_combined_gcp_geojson` instead.
    """
    features: list[dict] = []
    for cluster in clusters or []:
        try:
            lon = float(cluster["lon"])
            lat = float(cluster["lat"])
            point_count = int(cluster["point_count"])
        except (KeyError, TypeError, ValueError, OverflowError):
            continue
        if not (math.isfinite(lon) and math.isfinite(lat)):
            continue
        if not (-180.0 <= lon <= 180.0 and -90.0 <= lat <= 90.0):
            continue
        if point_count < 1:
            continue
        features.append(
            {
                "type": "Feature",
                "geometry": {"type": "Point", "coordinates": [lon, lat]},
                "properties": {"point_count": point_count},
            }
        )
    return {"type": "FeatureCollection", "features": features}


def build_combined_gcp_geojson(
    own_records: list[dict] | None,
    peer_points: list[dict] | None,
    map_kind: str,
) -> dict:
    """Combine own editable points and anonymous read-only peer points.

    Both populations are passed to the same Leaflet/Supercluster layer. Own
    points retain their GCP ID for selection/tooltips. Peer features contain
    coordinates and a source flag only; no contributor or GCP identifier is
    ever sent to the browser. Coincident records are intentionally preserved:
    they represent distinct persisted GCPs and are clustered by Leaflet.
    """
    own_collection = build_student_gcp_geojson(own_records or [], map_kind)
    features: list[dict] = []

    for feature in own_collection.get("features", []):
        properties = dict(feature.get("properties") or {})
        properties.update({"ownership": "mine", "read_only": False})
        feature["properties"] = properties
        features.append(feature)

    for point in peer_points or []:
        try:
            lon = float(point["lon"])
            lat = float(point["lat"])
        except (KeyError, TypeError, ValueError, OverflowError):
            continue
        if not (math.isfinite(lon) and math.isfinite(lat)):
            continue
        if not (-180.0 <= lon <= 180.0 and -90.0 <= lat <= 90.0):
            continue
        features.append(
            {
                "type": "Feature",
                "geometry": {"type": "Point", "coordinates": [lon, lat]},
                "properties": {"ownership": "other", "read_only": True},
            }
        )

    return {"type": "FeatureCollection", "features": features}
