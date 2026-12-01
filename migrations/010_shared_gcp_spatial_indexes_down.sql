-- Release 1 rollback: remove only the two additive GCP coordinate indexes.
-- GCP records and all existing application tables/data remain untouched.

BEGIN;

DROP INDEX IF EXISTS public.idx_gcps_reference_point_gix;
DROP INDEX IF EXISTS public.idx_gcps_historical_point_gix;

DELETE FROM public.gcp_schema_migrations
WHERE version = '010_shared_gcp_spatial_indexes';

COMMIT;
