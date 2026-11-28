-- Version: 2 (undo)   Author: Yug Patel   Date: 2026-11-12
-- Purpose: Reverse V002__add_migration_helpers.sql: remove the helper functions, the view
--          and the column affected_objects.
-- Objects: meta.schema_history (column affected_objects), meta.migration_in_progress,
--          meta.check_migration_finished(), meta.migration_in_force(),
--          meta.start_migration(), meta.finish_migration(), meta.v_migration_history
--
-- WARNING: DESTRUCTIVE. Dropping the column deletes what was recorded in it. After this
--          undo, no later migration can run until V002 is applied again.
-- Run on : a local or test database. On the shared database only if the team agreed.
BEGIN;

-- 1. Start. Stops if version 2 is not applied or a later version is still applied.
SELECT meta.start_migration(2, 'U002__add_migration_helpers.sql', 'UNDO');

-- 2. Refuse if rows of other versions have recorded objects: that information would be lost.
DO $$
DECLARE
    n bigint;
BEGIN
    SELECT count(*) INTO n FROM meta.schema_history
    WHERE version <> 2 AND affected_objects IS NOT NULL;
    IF n > 0 THEN
        RAISE EXCEPTION '% log row(s) of other versions have affected_objects recorded. This undo would delete that information; the team must decide first.', n;
    END IF;
END $$;

-- 3. Write the UNDO row while the helper still exists
SELECT meta.finish_migration(2, 'U002__add_migration_helpers.sql',
       'Undo: removed helper functions, marker table, view v_migration_history and column affected_objects',
       'meta.schema_history, meta.migration_in_progress, meta.check_migration_finished, meta.migration_in_force, meta.start_migration, meta.finish_migration, meta.v_migration_history',
       NULL, 'UNDO');

-- 4. The undo itself, in reverse order of creation. No CASCADE.
--    The marker check normally waits for COMMIT. Run it now, so the marker table has
--    nothing pending and can be dropped.
SET CONSTRAINTS ALL IMMEDIATE;
DROP VIEW meta.v_migration_history;
DROP FUNCTION meta.finish_migration(int, text, text, text, text, text);
DROP FUNCTION meta.start_migration(int, text, text);
DROP FUNCTION meta.migration_in_force(int);
DROP TABLE meta.migration_in_progress;
DROP FUNCTION meta.check_migration_finished();
ALTER TABLE meta.schema_history DROP COLUMN affected_objects;

COMMIT;

-- 5. Read-only: the newest rows of the log
SELECT version, type, installed_by, installed_on, description, script
FROM meta.schema_history
ORDER BY installed_rank DESC
LIMIT 5;
