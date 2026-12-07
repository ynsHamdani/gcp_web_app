from __future__ import annotations

from storage.shared_gcp_store import SharedGCPStore


class FakeCursor:
    def __init__(self, rows):
        self.rows = rows
        self.sql = None
        self.params = None

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc, traceback):
        return False

    def execute(self, sql, params=None):
        self.sql = sql
        self.params = params

    def fetchall(self):
        return self.rows


class FakeConnection:
    def __init__(self, rows):
        self.cursor_instance = FakeCursor(rows)

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc, traceback):
        return False

    def cursor(self, row_factory=None):
        assert row_factory is True
        return self.cursor_instance


class FakePool:
    def __init__(self, rows=None):
        self.connection_instance = FakeConnection(rows or [])
        self.calls = 0

    def connection(self):
        self.calls += 1
        return self.connection_instance


def test_reference_query_returns_all_peer_points_without_centroid_aggregation_or_cap():
    rows = [
        {"lon": 10.2, "lat": 56.1},
        {"lon": 10.2, "lat": 56.1},  # Coincident records remain distinct features.
        {"lon": 10.3, "lat": 56.2},
    ]
    pool = FakePool(rows)
    result = SharedGCPStore(pool).list_points_for_student(
        student_id=17,
        map_kind="reference",
        bounds=(9.0, 55.0, 11.0, 57.0),
    )

    sql = pool.connection_instance.cursor_instance.sql
    params = pool.connection_instance.cursor_instance.params
    select_clause = sql.split("FROM public.gcps AS g", 1)[0]
    assert "g.reference_lon AS lon" in select_clause
    assert "g.reference_lat AS lat" in select_clause
    for forbidden in ("gcp_id", "username", "email", "context_remark", "recorded_at", "student_id AS"):
        assert forbidden not in select_clause
    assert "ST_Intersects" in sql and "ST_MakeEnvelope" in sql
    assert "ST_SnapToGrid" not in sql
    assert "AVG(" not in sql.upper()
    assert "LIMIT" not in sql.upper()
    assert "g.student_id <> %s" in sql
    assert "g.gcp_status = 'confirmed'" in sql
    assert "contributor.is_active = TRUE" in sql
    assert "contributor.user_role IN ('student', 'admin', 'super_admin')" in sql
    assert "g.reference_layer_id" not in sql and "g.historical_layer_id" not in sql
    assert "ORDER BY g.reference_lon ASC, g.reference_lat ASC" in sql
    assert params == (17, 9.0, 55.0, 11.0, 57.0)
    assert result == [
        {"lon": 10.2, "lat": 56.1},
        {"lon": 10.2, "lat": 56.1},
        {"lon": 10.3, "lat": 56.2},
    ]


def test_historical_query_uses_historical_coordinates_and_is_independent():
    pool = FakePool([{"lon": 10.21, "lat": 56.11}])
    result = SharedGCPStore(pool).list_points_for_student(
        student_id=17,
        map_kind="historical",
        bounds=(9.5, 55.5, 10.5, 56.5),
    )
    sql = pool.connection_instance.cursor_instance.sql
    assert "g.historical_lon AS lon" in sql
    assert "g.historical_lat AS lat" in sql
    assert "g.reference_lon" not in sql
    assert result == [{"lon": 10.21, "lat": 56.11}]


def test_dateline_crossing_viewport_uses_two_spatial_envelopes():
    pool = FakePool([])
    SharedGCPStore(pool).list_points_for_student(
        student_id=17,
        map_kind="reference",
        bounds=(170.0, -20.0, -170.0, 20.0),
    )
    sql = pool.connection_instance.cursor_instance.sql
    params = pool.connection_instance.cursor_instance.params
    assert " OR " in sql
    assert "ST_MakeEnvelope(%s, %s, 180, %s, 4326)" in sql
    assert "ST_MakeEnvelope(-180, %s, %s, %s, 4326)" in sql
    assert params == (17, 170.0, -20.0, 20.0, -20.0, -170.0, 20.0)


def test_empty_and_invalid_database_rows_are_skipped_without_losing_valid_points():
    pool = FakePool([
        {"lon": 10.0, "lat": 56.0},
        {"lon": None, "lat": 56.0},
        {"lon": float("nan"), "lat": 56.0},
        {"lon": 181.0, "lat": 56.0},
        {"lon": 10.0, "lat": 91.0},
        {"lon": "not-a-number", "lat": 56.0},
    ])
    result = SharedGCPStore(pool).list_points_for_student(
        student_id=17,
        map_kind="reference",
        bounds=(9.0, 55.0, 11.0, 57.0),
    )
    assert result == [{"lon": 10.0, "lat": 56.0}]


def test_invalid_inputs_are_rejected_before_database_access():
    pool = FakePool([])
    store = SharedGCPStore(pool)
    base = {
        "student_id": 17,
        "map_kind": "reference",
        "bounds": (9.0, 55.0, 11.0, 57.0),
    }
    invalid = (
        {"student_id": 0},
        {"student_id": True},
        {"map_kind": "owner"},
        {"bounds": (9.0, 57.0, 11.0, 55.0)},
        {"bounds": (float("nan"), 55.0, 11.0, 57.0)},
        {"bounds": (9.0, 55.0, 9.0, 57.0)},
    )
    for changes in invalid:
        try:
            store.list_points_for_student(**(base | changes))
        except ValueError:
            pass
        else:
            raise AssertionError(f"Invalid input was not rejected: {changes}")
    assert pool.calls == 0
