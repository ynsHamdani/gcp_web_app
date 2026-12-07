from __future__ import annotations

"""Read-only, viewport-scoped queries for anonymous shared GCP markers."""

import math


class SharedGCPStore:
    """Fetch every confirmed peer point in a map viewport.

    Results contain only coordinates. Contributor/GCP identifiers, usernames,
    context, and timestamps are never selected. Clustering is performed once
    in the browser together with the authenticated student's own GCPs.
    """

    def __init__(self, pool):
        self.pool = pool

    @staticmethod
    def _positive_id(value, field_name: str) -> int:
        if isinstance(value, bool):
            raise ValueError(f"{field_name} must be a valid database ID.")
        try:
            result = int(value)
        except (TypeError, ValueError) as exc:
            raise ValueError(f"{field_name} must be a valid database ID.") from exc
        if result <= 0:
            raise ValueError(f"{field_name} must be a positive database ID.")
        return result

    @staticmethod
    def _validate_bounds(bounds) -> tuple[float, float, float, float]:
        """Validate (west, south, east, north), including date-line bounds."""
        if not isinstance(bounds, (list, tuple)) or len(bounds) != 4:
            raise ValueError("bounds must contain west, south, east and north.")
        try:
            west, south, east, north = (float(value) for value in bounds)
        except (TypeError, ValueError, OverflowError) as exc:
            raise ValueError("Map bounds must be numeric.") from exc

        if not all(math.isfinite(value) for value in (west, south, east, north)):
            raise ValueError("Map bounds must be finite numbers.")
        if not (-180.0 <= west <= 180.0 and -180.0 <= east <= 180.0):
            raise ValueError("Map longitude bounds must be between -180 and 180.")
        if not (-90.0 <= south < north <= 90.0):
            raise ValueError("Map latitude bounds must be ordered and between -90 and 90.")
        if west == east:
            raise ValueError("Map longitude bounds must cover a non-zero area.")
        return west, south, east, north

    def list_points_for_student(
        self,
        *,
        student_id: int,
        map_kind: str,
        bounds,
    ) -> list[dict[str, float]]:
        """Return all anonymous confirmed peer points intersecting a viewport.

        There is deliberately no LIMIT and no server-side grid aggregation:
        the old LIMIT could return a different subset between requests, while
        grid-centroid aggregation moved marker coordinates as the viewport
        changed. Stable coordinate ordering makes repeated responses
        deterministic. The map's single Supercluster layer groups these
        points together with the current student's personal points.
        """
        owner_id = self._positive_id(student_id, "student_id")
        if map_kind not in {"reference", "historical"}:
            raise ValueError("map_kind must be 'reference' or 'historical'.")

        west, south, east, north = self._validate_bounds(bounds)
        if map_kind == "reference":
            lon_column, lat_column = "reference_lon", "reference_lat"
        else:
            lon_column, lat_column = "historical_lon", "historical_lat"

        # Column identifiers come from this fixed whitelist. Keep this
        # geometry expression identical to the GiST expression indexes.
        point_expression = (
            f"ST_SetSRID(ST_MakePoint(g.{lon_column}, g.{lat_column}), 4326)"
        )
        if west < east:
            spatial_predicate = (
                f"ST_Intersects({point_expression}, "
                "ST_MakeEnvelope(%s, %s, %s, %s, 4326))"
            )
            spatial_parameters = (west, south, east, north)
        else:
            # A date-line-crossing viewport uses two indexed envelopes.
            spatial_predicate = (
                f"(ST_Intersects({point_expression}, "
                "ST_MakeEnvelope(%s, %s, 180, %s, 4326)) OR "
                f"ST_Intersects({point_expression}, "
                "ST_MakeEnvelope(-180, %s, %s, %s, 4326)))"
            )
            spatial_parameters = (west, south, north, south, east, north)

        sql = f"""
            SELECT
                g.{lon_column} AS lon,
                g.{lat_column} AS lat
            FROM public.gcps AS g
            WHERE g.student_id <> %s
              AND g.gcp_status = 'confirmed'
              AND EXISTS (
                  SELECT 1
                  FROM public.users AS contributor
                  WHERE contributor.user_id = g.student_id
                    AND contributor.is_active = TRUE
                    AND contributor.user_role IN ('student', 'admin', 'super_admin')
              )
              AND {spatial_predicate}
            ORDER BY g.{lon_column} ASC, g.{lat_column} ASC
        """
        parameters = (owner_id, *spatial_parameters)

        with self.pool.connection() as conn:
            with conn.cursor(row_factory=True) as cur:
                cur.execute(sql, parameters)
                rows = cur.fetchall()

        points: list[dict[str, float]] = []
        for row in rows:
            try:
                lon = float(row["lon"])
                lat = float(row["lat"])
            except (KeyError, TypeError, ValueError, OverflowError):
                continue
            if (
                math.isfinite(lon)
                and math.isfinite(lat)
                and -180.0 <= lon <= 180.0
                and -90.0 <= lat <= 90.0
            ):
                points.append({"lon": lon, "lat": lat})
        return points
