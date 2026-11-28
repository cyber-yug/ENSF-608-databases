-- History query C: everything one login has run
-- Safe  : READ-ONLY. May be run on any database, including the shared Neon database.
-- Use   : change the role name in the WHERE line, then run. Role names are lower case.
--         To list the logins that appear in the log:
--             SELECT DISTINCT installed_by FROM meta.schema_history ORDER BY 1;
SELECT 'V' || lpad(h.version::text, 3, '0')   AS version,
       h.type,
       h.installed_on                         AS executed_at,
       h.description,
       h.script                               AS filename
FROM meta.schema_history h
WHERE h.installed_by = 'yug'                  -- <-- change the role name here
ORDER BY h.installed_rank DESC;
