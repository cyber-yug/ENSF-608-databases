-- Version: 4 (EXAMPLE ONLY, undo)   Author: Yug Patel   Date: 2026-11-12
-- Purpose: Reverse V004__example_add_trip_cancellation_reason.sql
-- Objects: public.trip
--
-- WARNING: DESTRUCTIVE. Dropping the column deletes every cancellation reason stored in it.
--          This file refuses to run if any trip has a reason.
-- THIS IS A DEMONSTRATION. Do not run it on the shared database.
BEGIN;

-- 1. Start: stops if version 4 is not applied, or if a later version is still applied
SELECT meta.start_migration(4, 'U004__example_add_trip_cancellation_reason.sql', 'UNDO');

-- 2. The undo, in reverse order of the V file. First make sure nothing would be lost.
DO $$
DECLARE
    n bigint;
BEGIN
    SELECT count(*) INTO n FROM public.trip WHERE cancellation_reason IS NOT NULL;
    IF n > 0 THEN
        RAISE EXCEPTION '% trip(s) have a cancellation reason. This undo refuses to delete data.', n;
    END IF;
END $$;
ALTER TABLE public.trip DROP CONSTRAINT ck_trip_cancellation_reason;
ALTER TABLE public.trip DROP COLUMN cancellation_reason;

-- 3. Finish: writes a row of type UNDO
SELECT meta.finish_migration(4, 'U004__example_add_trip_cancellation_reason.sql',
       'Undo: removed column trip.cancellation_reason and its CHECK',
       'public.trip',
       NULL, 'UNDO');

COMMIT;

-- 4. Read-only: the newest rows of the log
SELECT version_label, type, executed_by, executed_at, description, filename, version_in_force
FROM meta.v_migration_history
ORDER BY installed_rank DESC
LIMIT 5;
