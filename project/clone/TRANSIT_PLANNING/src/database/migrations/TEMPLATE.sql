-- Version: <number>   Author: <your name>   Date: <yyyy-mm-dd>
-- Purpose: <one sentence: what changes and why>
-- Objects: <schema.object, schema.object>
-- Undo   : U<number>__<short_name>.sql
--
-- How to use this template
--   1. Save a copy as V<number>__<short_name>.sql, for example V004__add_route_number_unique.sql
--      (V, three digits, TWO underscores, small letters).
--   2. Replace 0 and 'V000__short_name.sql' below, in both places, with your number and file name.
--   3. Write your change in part 2 and describe it in part 3.
--   4. Run the WHOLE file, from BEGIN to COMMIT, with NO text selected in pgAdmin.
--      If only a part runs, the database refuses to save it: a migration that was started
--      but not finished is undone at COMMIT. A statement run completely on its own,
--      outside this file, is a manual change and is NOT recorded.
--
-- You do not write an INSERT into the log. finish_migration does it and fills in
-- who ran the file (your login) and when (the database clock) by itself.
BEGIN;

-- 1. Start: takes the migration lock, then stops if this version is already applied,
--    if an earlier version is missing, or if the file name does not fit the version.
SELECT meta.start_migration(0, 'V000__short_name.sql');

-- 2. The change goes here


-- 3. Finish: writes one row to meta.schema_history in the same transaction as the change.
SELECT meta.finish_migration(0, 'V000__short_name.sql',
       'What this migration changes',        -- WHAT, in one line (max 200 characters)
       'public.table_or_view_name');         -- WHERE: the objects you created or changed

COMMIT;

-- 4. Read-only: the newest rows of the log. Your row should be on top.
SELECT version_label, type, executed_by, executed_at, description, filename, affected_objects
FROM meta.v_migration_history
ORDER BY installed_rank DESC
LIMIT 5;
