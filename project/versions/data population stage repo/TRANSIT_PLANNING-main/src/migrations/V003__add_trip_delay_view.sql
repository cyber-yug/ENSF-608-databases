-- Version: 3   Author: Yug Patel   Date: 2026-11-12
-- Purpose: Add the view v_trip_delay. It calculates the derived attribute Delay_Min
--          (how many minutes a trip arrived late) instead of storing it in a column.
-- Objects: public.v_trip_delay
-- Undo   : U003__add_trip_delay_view.sql
-- Note   : Run the WHOLE file, from BEGIN to COMMIT, with NO text selected in pgAdmin.
BEGIN;

-- 1. Start: stops if version 3 is already applied or version 2 is missing
SELECT meta.start_migration(3, 'V003__add_trip_delay_view.sql');

-- 2. The change. A trip that has not arrived yet has no delay, so it is left out.
--    A negative number means the trip arrived early.
CREATE VIEW public.v_trip_delay AS
SELECT trip_id, schedule_id, service_date,
       round(extract(epoch FROM (actual_arrival - scheduled_arrival)) / 60) AS delay_min
FROM public.trip
WHERE actual_arrival IS NOT NULL;

-- 3. Finish: writes the log row. Who and when are filled in automatically.
SELECT meta.finish_migration(3, 'V003__add_trip_delay_view.sql',
       'Added view v_trip_delay (derived delay of a trip in minutes)',
       'public.v_trip_delay');

COMMIT;

-- 4. Read-only: the newest rows of the log. Your row should be on top.
SELECT version_label, type, executed_by, executed_at, description, filename, affected_objects
FROM meta.v_migration_history
ORDER BY installed_rank DESC
LIMIT 5;
