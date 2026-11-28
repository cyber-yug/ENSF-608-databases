-- History query D: was a particular version applied?
-- Safe  : READ-ONLY. May be run on any database, including the shared Neon database.
-- Use   : change the number in the first line, then run.
-- Result: one row with status APPLIED, UNDONE or NOT APPLIED, and who ran it last and when.
WITH wanted(version) AS (VALUES (2))          -- <-- change the version number here
SELECT w.version,
       CASE WHEN count(h.installed_rank) = 0 THEN 'NOT APPLIED'
            WHEN count(*) FILTER (WHERE h.type IN ('BASELINE', 'SQL'))
               > count(*) FILTER (WHERE h.type = 'UNDO') THEN 'APPLIED'
            ELSE 'UNDONE' END                                         AS status,
       count(*) FILTER (WHERE h.type IN ('BASELINE', 'SQL'))          AS times_applied,
       count(*) FILTER (WHERE h.type = 'UNDO')                        AS times_undone,
       (array_agg(h.script       ORDER BY h.installed_rank DESC))[1]  AS last_file,
       (array_agg(h.installed_by ORDER BY h.installed_rank DESC))[1]  AS last_run_by,
       max(h.installed_on)                                            AS last_run_at
FROM wanted w
LEFT JOIN meta.schema_history h ON h.version = w.version AND h.success
GROUP BY w.version;
