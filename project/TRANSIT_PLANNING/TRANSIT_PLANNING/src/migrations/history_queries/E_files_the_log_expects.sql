-- History query E: which files should exist in the repository, according to the log
-- Safe  : READ-ONLY. May be run on any database, including the shared Neon database.
-- Why   : PostgreSQL cannot look into your GitHub folder, so the comparison has two halves.
--         This query is the database half: one row per version with the file that applied it.
--         The folder half is done on your computer:
--           1. Run this query and look at the column forward_file.
--           2. Open src/database/migrations/ and check that every forward_file is there
--              (version 1 is the baseline, in schema/ and migrations/baseline/).
--           3. A V file in the folder that is NOT in this result has been written but not
--              applied to this database yet.
--         tests/baseline_migrations/check_migration_files.sh checks the folder half
--         (names, numbers, forward and undo pairs) without needing a database.
-- Column name_ok is false when a logged file name does not follow V###__name.sql or its
-- number is not the version.
SELECT h.version,
       CASE WHEN count(*) FILTER (WHERE h.type IN ('BASELINE', 'SQL'))
               > count(*) FILTER (WHERE h.type = 'UNDO') THEN 'APPLIED' ELSE 'UNDONE' END AS status,
       (array_agg(h.script ORDER BY h.installed_rank DESC)
            FILTER (WHERE h.type IN ('BASELINE', 'SQL')))[1]                               AS forward_file,
       (array_agg(h.script ORDER BY h.installed_rank DESC)
            FILTER (WHERE h.type = 'UNDO'))[1]                                             AS undo_file_used,
       bool_and(h.type = 'BASELINE'
                OR h.script ~ ('^' || CASE h.type WHEN 'UNDO' THEN 'U' ELSE 'V' END
                               || lpad(h.version::text, 3, '0') || '__[a-z0-9]+(_[a-z0-9]+)*\.sql$')) AS name_ok
FROM meta.schema_history h
WHERE h.success
GROUP BY h.version
ORDER BY h.version;
