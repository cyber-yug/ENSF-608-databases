-- History query A: every row of the migration log, oldest first
-- Safe  : READ-ONLY. May be run on any database, including the shared Neon database.
-- Shows : which version, which file, what it changed, when it ran and which login ran it.
-- Note  : to_jsonb(h) ->> 'affected_objects' reads the column affected_objects if it exists
--         and gives NULL if it does not, so this query also works before version 2 is applied.
SELECT 'V' || lpad(h.version::text, 3, '0')   AS version,
       h.type,
       h.script                               AS filename,
       h.description,
       to_jsonb(h) ->> 'affected_objects'     AS affected_objects,
       h.installed_on                         AS executed_at,
       h.installed_by                         AS executed_by,
       h.success
FROM meta.schema_history h
ORDER BY h.installed_rank;
