-- Test T01: structure check                                   Date: 2026-11-12
-- Author : ENSF 608 Group 12 (written by Yug Patel)
-- Purpose: Check that a database has the 34 approved tables with the same columns, keys,
--          constraints and indexes as schema/baseline_from_sqlserver.sql (version 1).
-- Safe   : READ-ONLY. It only reads the PostgreSQL catalog, so it may be run on any
--          database, including the shared Neon database.
-- Result : one row per check in the Data Output tab. Every row should say PASS.
--          Row 12 says INFO: it only lists other tables (for example PostGIS's spatial_ref_sys).
-- Note   : the expected numbers were taken from a database built with the single-file
--          baseline on PostgreSQL 18.6. If a later migration (V005 ...) changes a
--          table, rows 4 to 11 are expected to change too.
-- Updated: 2026-11-24 for version 4. The file finds out itself which version it looks at:
--          if the table community_stop exists, it uses the version 4 names (community_stop,
--          proposal_stop) and the version 4 fingerprint (row 11); otherwise version 1.
--          V004 only renames and adds NOT NULL, so rows 1 to 10 are the same for both.
WITH v4 AS (
    SELECT to_regclass('public.community_stop') IS NOT NULL AS yes
),
base_tables(name) AS (VALUES
    ('app_user'), ('employee'), ('rider'), ('rider_accessibility_need'), ('planner'),
    ('inspector'), ('maintenance_worker'), ('community'), ('demographic'), ('transport_mode'),
    ('postal_area'), ('provider'), ('route'), ('stop'), ('route_serves_stop'),
    ('community_route_stop'), ('schedule'), ('vehicle'), ('trip'), ('feature_type'),
    ('vehicle_feature'), ('stop_feature'), ('incident_report'), ('inspection'),
    ('inspection_incident'), ('inspection_note'), ('maintenance_order'), ('inspection_finding'),
    ('planning_proposal'), ('evaluation'), ('evaluation_comment'), ('proposal_community'),
    ('proposal_route'), ('proposal_route_stop')
),
app_tables(name) AS (
    SELECT CASE WHEN v4.yes AND b.name = 'community_route_stop' THEN 'community_stop'
                WHEN v4.yes AND b.name = 'proposal_route_stop'  THEN 'proposal_stop'
                ELSE b.name END
    FROM base_tables b CROSS JOIN v4
),
expected(check_no, check_name, expected) AS (VALUES
    ( 1, 'Application tables present (of 34)',        '34'),
    ( 2, 'Missing application tables',                'none'),
    ( 3, 'Tables that have a primary key',            '34'),
    ( 4, 'Foreign keys',                              '48'),
    ( 5, 'CHECK constraints',                         '60'),
    ( 6, 'UNIQUE constraints',                        '7'),
    ( 7, 'Columns',                                   '157'),
    ( 8, 'Identity columns (GENERATED ALWAYS)',       '15'),
    ( 9, 'Virtual generated columns',                 '1'),
    (10, 'Indexes that do not belong to a constraint', '1'),
    (11, 'Structure fingerprint (md5 of all definitions)',
         CASE WHEN (SELECT yes FROM v4) THEN '6e43284d0678723a1e7f269c224ff0fe' ELSE 'f49ee3049858a67f86fff4fa3edec462' END),
    (12, 'Other tables in schema public',             '(information only)')
),
tbl AS (            -- the application tables that really exist
    SELECT c.oid, c.relname::text AS relname
    FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    JOIN app_tables t ON t.name = c.relname
    WHERE n.nspname = 'public' AND c.relkind = 'r'
),
con AS (            -- their primary keys (p), foreign keys (f), checks (c) and uniques (u)
    SELECT tbl.relname, k.oid, k.conname::text AS conname, k.contype, k.conindid
    FROM pg_constraint k
    JOIN tbl ON tbl.oid = k.conrelid
    WHERE k.contype IN ('p', 'f', 'c', 'u')
),
col AS (            -- their columns, numbered in order
    SELECT tbl.relname, a.attname::text AS attname, a.atttypid, a.atttypmod, a.attnotnull,
           a.attidentity, a.attgenerated, a.attrelid, a.attnum,
           row_number() OVER (PARTITION BY a.attrelid ORDER BY a.attnum) AS pos
    FROM pg_attribute a
    JOIN tbl ON tbl.oid = a.attrelid
    WHERE a.attnum > 0 AND NOT a.attisdropped
),
idx AS (            -- indexes created with CREATE INDEX (not by a PRIMARY KEY or UNIQUE)
    SELECT tbl.relname, pg_get_indexdef(i.indexrelid) AS indexdef
    FROM pg_index i
    JOIN tbl ON tbl.oid = i.indrelid
    WHERE NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.indexrelid)
),
lines AS (          -- one text line per column, constraint and index
    SELECT 'col|' || col.relname || '|' || col.pos || '|' || col.attname || '|'
           || format_type(col.atttypid, col.atttypmod) || '|' || col.attnotnull::text || '|'
           || col.attidentity::text || '|' || col.attgenerated::text || '|'
           || coalesce(pg_get_expr(d.adbin, d.adrelid), '') AS line
    FROM col
    LEFT JOIN pg_attrdef d ON d.adrelid = col.attrelid AND d.adnum = col.attnum
    UNION ALL
    SELECT 'con|' || relname || '|' || conname || '|' || pg_get_constraintdef(oid) FROM con
    UNION ALL
    SELECT 'idx|' || relname || '|' || indexdef FROM idx
),
actual(check_no, actual) AS (
    SELECT 1, (SELECT count(*) FROM tbl)::text
    UNION ALL
    SELECT 2, coalesce((SELECT string_agg(name, ', ' ORDER BY name) FROM app_tables
                        WHERE name NOT IN (SELECT relname FROM tbl)), 'none')
    UNION ALL
    SELECT 3, (SELECT count(DISTINCT relname) FROM con WHERE contype = 'p')::text
    UNION ALL
    SELECT 4, (SELECT count(*) FROM con WHERE contype = 'f')::text
    UNION ALL
    SELECT 5, (SELECT count(*) FROM con WHERE contype = 'c')::text
    UNION ALL
    SELECT 6, (SELECT count(*) FROM con WHERE contype = 'u')::text
    UNION ALL
    SELECT 7, (SELECT count(*) FROM col)::text
    UNION ALL
    SELECT 8, (SELECT count(*) FROM col WHERE attidentity = 'a')::text
    UNION ALL
    SELECT 9, (SELECT count(*) FROM col WHERE attgenerated = 'v')::text
    UNION ALL
    SELECT 10, (SELECT count(*) FROM idx)::text
    UNION ALL
    SELECT 11, (SELECT md5(string_agg(line, E'\n' ORDER BY line COLLATE "C")) FROM lines)
    UNION ALL
    SELECT 12, coalesce((SELECT string_agg(c.relname::text, ', ' ORDER BY c.relname)
                         FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
                         WHERE n.nspname = 'public' AND c.relkind = 'r'
                           AND c.relname NOT IN (SELECT name FROM app_tables)), 'none')
)
SELECT e.check_no, e.check_name, e.expected, a.actual,
       CASE WHEN e.check_no = 12 THEN 'INFO'
            WHEN e.expected = a.actual THEN 'PASS'
            ELSE 'FAIL' END AS result
FROM expected e
JOIN actual a USING (check_no)
ORDER BY e.check_no;
