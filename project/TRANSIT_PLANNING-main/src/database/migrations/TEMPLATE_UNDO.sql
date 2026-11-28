-- Version: <number> (undo)   Author: <your name>   Date: <yyyy-mm-dd>
-- Purpose: Reverse V<number>__<short_name>.sql
-- Objects: <schema.object, schema.object>
--
-- WARNING: say here what is lost when this file runs (a dropped column loses its values,
--          a dropped table loses its rows). If nothing is lost, say so.
--
-- How to use this template
--   1. Save a copy as U<number>__<short_name>.sql, with the SAME number and name as the V file.
--   2. Replace 0 and 'U000__short_name.sql' below, in both places.
--   3. Write the opposite of the V file in part 2, in reverse order. Do not add CASCADE to
--      get rid of an error: the error means something else still needs that object.
--   4. Run the WHOLE file, from BEGIN to COMMIT, with NO text selected in pgAdmin.
--      If only a part runs, the database refuses to save it: a migration that was started
--      but not finished is undone at COMMIT. A statement run completely on its own,
--      outside this file, is a manual change and is NOT recorded.
BEGIN;

-- 1. Start: stops if the version is not applied, or if a later version is still applied
--    (undo goes in reverse order).
SELECT meta.start_migration(0, 'U000__short_name.sql', 'UNDO');

-- 2. The undo goes here


-- 3. Finish: writes one row of type UNDO to meta.schema_history.
SELECT meta.finish_migration(0, 'U000__short_name.sql',
       'Undo: what this file removes',       -- WHAT
       'public.table_or_view_name',          -- WHERE
       NULL, 'UNDO');

COMMIT;

-- 4. Read-only: the newest rows of the log
SELECT version_label, type, executed_by, executed_at, description, filename, version_in_force
FROM meta.v_migration_history
ORDER BY installed_rank DESC
LIMIT 5;
