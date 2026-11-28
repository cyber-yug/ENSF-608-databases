-- Neon dev check N2: which migration versions are applied?
-- Safe  : READ-ONLY. One SELECT. It changes nothing.
-- Needs : meta.schema_history (check N1 says if it exists). Works before and after version 2.
-- Before V004, confirm versions 2 and 3 are the expected files and version 4 is free.
-- If version 4 is already in use, choose the next free version and coordinate the filename.
SELECT h.version,
       CASE WHEN count(*) FILTER (WHERE h.type IN ('BASELINE', 'SQL'))
               > count(*) FILTER (WHERE h.type = 'UNDO') THEN 'APPLIED' ELSE 'UNDONE' END AS status,
       (array_agg(h.type         ORDER BY h.installed_rank DESC))[1] AS last_type,
       (array_agg(h.script       ORDER BY h.installed_rank DESC))[1] AS last_file,
       (array_agg(h.description  ORDER BY h.installed_rank DESC))[1] AS last_description,
       (array_agg(h.installed_by ORDER BY h.installed_rank DESC))[1] AS last_run_by,
       max(h.installed_on)                                           AS last_run_at,
       count(*)                                                      AS log_rows
FROM meta.schema_history h
WHERE h.success
GROUP BY h.version
ORDER BY h.version;
