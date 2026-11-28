-- Version: 4 (EXAMPLE ONLY)   Author: Yug Patel   Date: 2026-11-12
-- Purpose: Show a complete migration made from TEMPLATE.sql: add a column and a rule to TRIP.
-- Objects: public.trip
-- Undo   : U004__example_add_trip_cancellation_reason.sql
--
-- THIS IS A DEMONSTRATION. The column cancellation_reason is NOT part of the approved
-- 34-table schema. Do not run this file on the shared database. The number 4 is only the
-- next number on a fresh local test database; the real version 4 belongs to whoever takes it.
--
-- To try it on your own local test database, run this line first in the same query tab:
--     SET itpms.allow_example = 'yes';
-- Without that line the file stops in part 0 and changes nothing.
BEGIN;

-- 0. Safety latch, only in this example file
DO $$
BEGIN
    IF current_setting('itpms.allow_example', true) IS DISTINCT FROM 'yes' THEN
        RAISE EXCEPTION 'This is the demonstration migration. It only runs after SET itpms.allow_example = ''yes''; on a local test database.';
    END IF;
END $$;

-- 1. Start
SELECT meta.start_migration(4, 'V004__example_add_trip_cancellation_reason.sql');

-- 2. The change: a new optional column, and a rule that only a cancelled trip can have a reason
ALTER TABLE public.trip
    ADD COLUMN cancellation_reason varchar(200) NULL;
ALTER TABLE public.trip
    ADD CONSTRAINT ck_trip_cancellation_reason
    CHECK (cancellation_reason IS NULL OR trip_status = 'Cancelled');

-- 3. Finish: who and when are filled in automatically
SELECT meta.finish_migration(4, 'V004__example_add_trip_cancellation_reason.sql',
       'Added column trip.cancellation_reason and a CHECK that only a cancelled trip can have a reason',
       'public.trip');

COMMIT;

-- 4. Read-only: the newest rows of the log
SELECT version_label, type, executed_by, executed_at, description, filename, affected_objects
FROM meta.v_migration_history
ORDER BY installed_rank DESC
LIMIT 5;
