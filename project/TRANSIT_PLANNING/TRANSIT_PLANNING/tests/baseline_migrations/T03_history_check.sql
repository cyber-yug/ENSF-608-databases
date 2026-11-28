-- Test T03: migration history check                            Date: 2026-11-12
-- Author : ENSF 608 Group 12 (written by Yug Patel)
-- Purpose: Check that meta.schema_history tells a consistent story: the baseline is
--          recorded once, no version is applied twice, nothing failed, no number is skipped,
--          and every row says who ran it and when.
-- Safe   : READ-ONLY. May be run on any database, including the shared Neon database.
--          It works before and after version 2 (it does not need the helper functions).
-- Result : one row per check in the Data Output tab. Rows 1 to 7 should say PASS.
--          Row 8 says INFO: it lists logged file names that do not follow
--          V###__name.sql / U###__name.sql or whose number is not the version.
-- How a version counts as "in force": rows of type BASELINE or SQL apply it, a row of
-- type UNDO takes it back. In force = (apply rows) - (undo rows), which must be 0 or 1.
WITH log AS (
    SELECT * FROM meta.schema_history
),
per_version AS (
    SELECT version,
           count(*) FILTER (WHERE success AND type IN ('BASELINE', 'SQL')) AS applied,
           count(*) FILTER (WHERE success AND type = 'UNDO')               AS undone
    FROM log
    GROUP BY version
),
checks(check_no, check_name, expected, actual) AS (
    SELECT 1, 'Baseline (version 1, type BASELINE) recorded exactly once', '1',
           (SELECT count(*) FROM log WHERE version = 1 AND type = 'BASELINE' AND success)::text
    UNION ALL
    SELECT 2, 'Versions applied more than once without an undo', 'none',
           coalesce((SELECT string_agg(version::text, ', ' ORDER BY version)
                     FROM per_version WHERE applied - undone > 1), 'none')
    UNION ALL
    SELECT 3, 'Versions undone more often than applied', 'none',
           coalesce((SELECT string_agg(version::text, ', ' ORDER BY version)
                     FROM per_version WHERE undone > applied), 'none')
    UNION ALL
    SELECT 4, 'Rows recorded with success = false', '0',
           (SELECT count(*) FROM log WHERE NOT success)::text
    UNION ALL
    SELECT 5, 'Version numbers skipped between 1 and the highest', 'none',
           coalesce((SELECT string_agg(g::text, ', ' ORDER BY g)
                     FROM generate_series(1, (SELECT coalesce(max(version), 0) FROM log)) AS g
                     WHERE g NOT IN (SELECT version FROM log)), 'none')
    UNION ALL
    SELECT 6, 'Rows without a login (who) or a time (when)', '0',
           (SELECT count(*) FROM log
            WHERE installed_by IS NULL OR btrim(installed_by) = '' OR installed_on IS NULL)::text
    UNION ALL
    SELECT 7, 'Rows with a time in the future', '0',
           (SELECT count(*) FROM log WHERE installed_on > localtimestamp + interval '5 minutes')::text
    UNION ALL
    SELECT 8, 'Logged file names that do not fit their version', '(information only)',
           coalesce((SELECT string_agg(script, ', ' ORDER BY installed_rank)
                     FROM log
                     WHERE type <> 'BASELINE'
                       AND script !~ ('^' || CASE type WHEN 'UNDO' THEN 'U' ELSE 'V' END
                                      || lpad(version::text, 3, '0') || '__[a-z0-9]+(_[a-z0-9]+)*\.sql$')), 'none')
)
SELECT check_no, check_name, expected, actual,
       CASE WHEN check_no = 8 THEN 'INFO'
            WHEN expected = actual THEN 'PASS'
            ELSE 'FAIL' END AS result
FROM checks
ORDER BY check_no;
