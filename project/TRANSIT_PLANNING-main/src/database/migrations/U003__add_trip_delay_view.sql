-- Version: 3 (undo)   Author: Yug Patel   Date: 2026-11-12
-- Purpose: Reverse V003__add_trip_delay_view.sql
-- Objects: public.v_trip_delay
--
-- WARNING: Nothing is lost. A view stores no data; the trips stay in public.trip.
-- Note   : Run the WHOLE file, from BEGIN to COMMIT, with NO text selected in pgAdmin.
BEGIN;

-- 1. Start: stops if version 3 is not applied, or if a later version is still applied
SELECT meta.start_migration(3, 'U003__add_trip_delay_view.sql', 'UNDO');

-- 2. The undo. No CASCADE: if another object uses the view, this stops with an error.
DROP VIEW public.v_trip_delay;

-- 3. Finish: writes one row of type UNDO
SELECT meta.finish_migration(3, 'U003__add_trip_delay_view.sql',
       'Undo: removed view v_trip_delay',
       'public.v_trip_delay',
       NULL, 'UNDO');

COMMIT;

-- 4. Read-only: the newest rows of the log
SELECT version_label, type, executed_by, executed_at, description, filename, version_in_force
FROM meta.v_migration_history
ORDER BY installed_rank DESC
LIMIT 5;
