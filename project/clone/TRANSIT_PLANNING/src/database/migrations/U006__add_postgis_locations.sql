-- Version: 6 (undo)   Author: Gautam Patel   Date: 2026-11-26
-- Purpose: Reverse V006__add_postgis_locations.sql
-- Objects: public.stop (column location, index ix_stop_location), public.community (column location)
--
-- WARNING: Nothing is lost. location is calculated from latitude and longitude, which stay.
--          The PostGIS extension itself is NOT dropped: Neon had it before V006, and other
--          objects (spatial_ref_sys) belong to it. Drop it by hand only if the team agrees.
-- Note   : Run the WHOLE file, from BEGIN to COMMIT, with NO text selected in pgAdmin.
BEGIN;

-- 1. Start: stops if version 6 is not applied, or if a later version is still applied
SELECT meta.start_migration(6, 'U006__add_postgis_locations.sql', 'UNDO');

-- 2. The undo, in reverse order of V006. No CASCADE: if a view uses a column, this stops.
ALTER TABLE public.community DROP COLUMN location;
DROP INDEX public.ix_stop_location;
ALTER TABLE public.stop DROP COLUMN location;

-- 3. Finish: writes one row of type UNDO
SELECT meta.finish_migration(6, 'U006__add_postgis_locations.sql',
       'Undo: removed location columns on stop and community and index ix_stop_location (PostGIS kept)',
       'public.stop, public.ix_stop_location, public.community',
       NULL, 'UNDO');

COMMIT;

-- 4. Read-only: the newest rows of the log
SELECT version_label, type, executed_by, executed_at, description, filename, version_in_force
FROM meta.v_migration_history
ORDER BY installed_rank DESC
LIMIT 5;
