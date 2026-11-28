-- History query B: the 10 newest successful migrations, newest first
-- Safe  : READ-ONLY. May be run on any database, including the shared Neon database.
-- Shows : the same columns as query A, but only rows that applied a change (not undo rows).
SELECT 'V' || lpad(h.version::text, 3, '0')   AS version,
       h.installed_by                         AS executed_by,
       h.installed_on                         AS executed_at,
       h.description,
       h.script                               AS filename,
       to_jsonb(h) ->> 'affected_objects'     AS affected_objects
FROM meta.schema_history h
WHERE h.success
  AND h.type IN ('BASELINE', 'SQL')
ORDER BY h.installed_rank DESC
LIMIT 10;
