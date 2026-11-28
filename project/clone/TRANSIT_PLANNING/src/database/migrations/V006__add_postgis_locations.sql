-- Version: 6   Author: Gautam Patel   Date: 2026-11-26
-- Purpose: Add PostGIS point locations to stop and community, so the SDG 11.2.1 queries
--          (Q01, Q02) can measure distance in metres with ST_Distance and ST_DWithin.
-- Objects: extension postgis, public.stop (column location, index ix_stop_location),
--          public.community (column location)
-- Undo   : U006__add_postgis_locations.sql
-- Note   : Run the WHOLE file, from BEGIN to COMMIT, with NO text selected in pgAdmin.
--
-- location is a STORED generated column built from latitude and longitude. Nobody writes
-- to it: it is always recalculated from the two columns we already have, so it can never
-- disagree with them (same idea as the derived attributes in section 7 of the
-- normalization report). Distances are straight lines on the earth's surface, not
-- walking routes along streets.
BEGIN;

-- 1. Start: stops if version 6 is already applied or version 5 is missing
SELECT meta.start_migration(6, 'V006__add_postgis_locations.sql');

-- 2. Guard: PostGIS must be available on this server. Neon has it; a local
--    PostgreSQL needs it installed first (Stack Builder > Spatial Extensions).
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_available_extensions WHERE name = 'postgis') THEN
        RAISE EXCEPTION 'V006 stopped: PostGIS is not installed on this server. Install it first, then run this file again.';
    END IF;
END $$;

-- 3. The change. IF NOT EXISTS because the extension may already be there (check N4).
CREATE EXTENSION IF NOT EXISTS postgis;

ALTER TABLE public.stop
    ADD COLUMN location geography(Point, 4326)
    GENERATED ALWAYS AS (
        ST_SetSRID(ST_MakePoint(longitude::double precision, latitude::double precision), 4326)::geography
    ) STORED;
COMMENT ON COLUMN public.stop.location IS
    'Derived (V006): the stop position as a PostGIS point, calculated from latitude and longitude. Read-only.';

-- 1,184 stops: the GiST index lets ST_DWithin skip stops that are far away
CREATE INDEX ix_stop_location ON public.stop USING gist (location);

-- Only 12 communities, so no index is needed here
ALTER TABLE public.community
    ADD COLUMN location geography(Point, 4326)
    GENERATED ALWAYS AS (
        ST_SetSRID(ST_MakePoint(longitude::double precision, latitude::double precision), 4326)::geography
    ) STORED;
COMMENT ON COLUMN public.community.location IS
    'Derived (V006): the community centre point as a PostGIS point, calculated from latitude and longitude. Read-only.';

-- 4. Finish: writes the log row
SELECT meta.finish_migration(6, 'V006__add_postgis_locations.sql',
       'Added PostGIS and generated location columns on stop and community, with a GiST index on stop',
       'extension postgis, public.stop, public.ix_stop_location, public.community');

COMMIT;

-- 5. Read-only: the newest rows of the log. Your row should be on top.
SELECT version_label, type, executed_by, executed_at, description, filename, affected_objects
FROM meta.v_migration_history
ORDER BY installed_rank DESC
LIMIT 5;
