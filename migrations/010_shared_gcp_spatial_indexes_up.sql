-- Release 1: indexes for anonymous, viewport-scoped shared GCP queries.
-- Target: the existing public.gcps HASH-partitioned table (PostGIS required).
-- Run as the schema owner, not as gcp_app_runtime.

BEGIN;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_extension WHERE extname = 'postgis'
    ) THEN
        RAISE EXCEPTION 'PostGIS is required for Release 1 shared-GCP spatial indexes.';
    END IF;
    IF to_regclass('public.gcps') IS NULL THEN
        RAISE EXCEPTION 'Expected partitioned table public.gcps was not found.';
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'gcps'
          AND column_name = 'reference_lon'
    ) OR NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'gcps'
          AND column_name = 'reference_lat'
    ) OR NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'gcps'
          AND column_name = 'historical_lon'
    ) OR NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'gcps'
          AND column_name = 'historical_lat'
    ) THEN
        RAISE EXCEPTION 'The public.gcps coordinate schema does not match Release 1.';
    END IF;
END $$;

-- The expressions exactly match the ST_Intersects predicates used by
-- storage/shared_gcp_store.py. PostgreSQL creates corresponding child indexes
-- for all partitions of public.gcps.
CREATE INDEX IF NOT EXISTS idx_gcps_reference_point_gix
    ON public.gcps USING GIST (
        ST_SetSRID(ST_MakePoint(reference_lon, reference_lat), 4326)
    );

CREATE INDEX IF NOT EXISTS idx_gcps_historical_point_gix
    ON public.gcps USING GIST (
        ST_SetSRID(ST_MakePoint(historical_lon, historical_lat), 4326)
    );

INSERT INTO public.gcp_schema_migrations (version)
VALUES ('010_shared_gcp_spatial_indexes')
ON CONFLICT (version) DO NOTHING;

COMMIT;
