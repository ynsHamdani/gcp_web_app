from __future__ import annotations

from services.shared_gcp_geojson import build_combined_gcp_geojson, build_shared_gcp_geojson


def _own_record(gcp_id="mine-1", lon=10.2, lat=56.1):
    return {
        "gcp_id": gcp_id,
        "reference": {"lon": lon, "lat": lat},
        "historical": {"lon": lon + 0.01, "lat": lat + 0.01},
    }


def test_personal_and_peer_points_share_one_feature_collection_and_preserve_coincident_points():
    collection = build_combined_gcp_geojson(
        [_own_record()],
        [
            {"lon": 10.2, "lat": 56.1},  # Intentionally coincident with own GCP.
            {"lon": 10.3, "lat": 56.2},
        ],
        "reference",
    )
    assert collection["type"] == "FeatureCollection"
    assert len(collection["features"]) == 3
    mine = collection["features"][0]
    peers = collection["features"][1:]
    assert mine["id"] == "mine-1"
    assert mine["properties"]["ownership"] == "mine"
    assert mine["properties"]["read_only"] is False
    assert all(item["properties"] == {"ownership": "other", "read_only": True} for item in peers)
    assert peers[0]["geometry"] == mine["geometry"]
    serialized = str(peers)
    for private_field in ("gcp_id", "student_id", "username", "email", "context", "recorded_at"):
        assert private_field not in serialized


def test_combined_geojson_uses_map_specific_coordinates_and_skips_invalid_points():
    collection = build_combined_gcp_geojson(
        [_own_record(lon=10.2, lat=56.1)],
        [
            {"lon": 10.0, "lat": 56.0},
            {"lon": 181.0, "lat": 56.0},
            {"lon": 10.0, "lat": float("nan")},
            {"lat": 56.0},
        ],
        "historical",
    )
    assert len(collection["features"]) == 2
    coords = collection["features"][0]["geometry"]["coordinates"]
    assert abs(coords[0] - 10.21) < 1e-12 and abs(coords[1] - 56.11) < 1e-12
    assert collection["features"][1]["geometry"]["coordinates"] == [10.0, 56.0]


def test_legacy_peer_geojson_helper_remains_backward_compatible_and_anonymous():
    collection = build_shared_gcp_geojson([
        {"lon": 10.0, "lat": 56.0, "point_count": 7},
        {"lon": 181.0, "lat": 56.0, "point_count": 2},
        {"lon": 10.0, "lat": float("nan"), "point_count": 3},
        {"lon": 10.0, "lat": 56.0, "point_count": 0},
    ])
    assert collection["type"] == "FeatureCollection"
    assert len(collection["features"]) == 1
    feature = collection["features"][0]
    assert "id" not in feature
    assert feature["properties"] == {"point_count": 7}


def test_empty_combined_collection_is_valid():
    assert build_combined_gcp_geojson([], [], "reference") == {
        "type": "FeatureCollection",
        "features": [],
    }
