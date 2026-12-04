from __future__ import annotations

import pytest

from storage.gcp_public_id import (
    decode_gcp_public_id,
    encode_gcp_public_id,
)
from storage.gcp_store import PostgresGCPStore
from storage.semantic_gcp_store import SemanticGCPStore


@pytest.mark.parametrize(
    "primary_key",
    [1, 2, 52, 9999, 123456789, 2**31, 2**63 - 1],
)
def test_public_id_round_trip_and_store_integration(primary_key):
    public_id = encode_gcp_public_id(primary_key)

    assert public_id.startswith("GCP-X")
    assert decode_gcp_public_id(public_id) == primary_key
    assert PostgresGCPStore._display_id(primary_key) == public_id
    assert PostgresGCPStore._db_id(public_id) == primary_key

    # The active app store inherits the same identifier contract.
    assert SemanticGCPStore._display_id(primary_key) == public_id
    assert SemanticGCPStore._db_id(public_id) == primary_key


def test_public_ids_are_stable_and_collision_free_for_a_range():
    generated = [encode_gcp_public_id(value) for value in range(1, 5001)]

    assert encode_gcp_public_id(52) == encode_gcp_public_id(52)
    assert len(generated) == len(set(generated))
    assert all(decode_gcp_public_id(code) == value for value, code in enumerate(generated, start=1))



def test_database_rows_are_exposed_with_public_ids_in_both_stores():
    row = {
        "gcp_id": 52,
        "recorded_at": "2026-12-04T10:00:00+00:00",
        "crs": "EPSG:25832",
        "reference_layer_id": 2,
        "historical_layer_id": 8,
        "student_id": 3,
        "reference_x": 500000.0,
        "reference_y": 6200000.0,
        "reference_lon": 10.2,
        "reference_lat": 56.1,
        "historical_pixel": 123.5,
        "historical_line": 456.5,
        "historical_x": 500002.0,
        "historical_y": 6200001.0,
        "historical_lon": 10.2001,
        "historical_lat": 56.1001,
        "offset_m": 2.24,
        "gcp_status": "confirmed",
    }
    expected = encode_gcp_public_id(52)

    assert PostgresGCPStore._row_to_record(row)["gcp_id"] == expected
    assert SemanticGCPStore._row_to_record(row)["gcp_id"] == expected

def test_legacy_and_numeric_identifiers_remain_accepted():
    assert PostgresGCPStore._db_id("GCP-0052") == 52
    assert PostgresGCPStore._db_id("GCP-52") == 52
    assert PostgresGCPStore._db_id("52") == 52
    assert PostgresGCPStore._db_id(52) == 52


def test_corrupted_public_id_is_rejected_by_store_parser():
    public_id = encode_gcp_public_id(52)
    replacement = "1" if public_id[-1] != "1" else "2"
    corrupted = public_id[:-1] + replacement

    with pytest.raises(ValueError):
        decode_gcp_public_id(corrupted)
    with pytest.raises(KeyError):
        PostgresGCPStore._db_id(corrupted)


def test_invalid_primary_keys_are_rejected():
    for value in (0, -1, 2**63, True):
        with pytest.raises((TypeError, ValueError)):
            encode_gcp_public_id(value)


def test_malformed_public_ids_are_rejected():
    for value in ("", "GCP-X", "GCP-X!abc", "OTHER-123"):
        with pytest.raises(ValueError):
            decode_gcp_public_id(value)
