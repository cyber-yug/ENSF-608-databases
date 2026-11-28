-- Neon dev check N3: are the 34 application tables there, and what else is in public?
-- Safe  : READ-ONLY. One SELECT. It changes nothing.
-- Expect: the first row says "34 of 34 application tables present".
--         Then one row per application table with present = true.
--         Then every other table in public, marked NOT AN APPLICATION TABLE. PostGIS's
--         spatial_ref_sys shows belongs_to_extension = postgis. Anything else in that
--         group is something the team should know about.
WITH app_tables(name) AS (VALUES
    ('app_user'), ('employee'), ('rider'), ('rider_accessibility_need'), ('planner'),
    ('inspector'), ('maintenance_worker'), ('community'), ('demographic'), ('transport_mode'),
    ('postal_area'), ('provider'), ('route'), ('stop'), ('route_serves_stop'),
    ('community_route_stop'), ('schedule'), ('vehicle'), ('trip'), ('feature_type'),
    ('vehicle_feature'), ('stop_feature'), ('incident_report'), ('inspection'),
    ('inspection_incident'), ('inspection_note'), ('maintenance_order'), ('inspection_finding'),
    ('planning_proposal'), ('evaluation'), ('evaluation_comment'), ('proposal_community'),
    ('proposal_route'), ('proposal_route_stop')
),
public_tables AS (
    SELECT c.relname::text AS name,
           pg_get_userbyid(c.relowner)::text AS owner,
           (SELECT e.extname::text FROM pg_depend d JOIN pg_extension e ON e.oid = d.refobjid
            WHERE d.classid = 'pg_class'::regclass AND d.objid = c.oid AND d.deptype = 'e') AS extension
    FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public' AND c.relkind = 'r'
)
SELECT 0 AS sort_group,
       (SELECT count(*) FROM app_tables a JOIN public_tables p ON p.name = a.name)
           || ' of 34 application tables present' AS table_name,
       'SUMMARY' AS kind, NULL::boolean AS present, NULL::text AS owner, NULL::text AS belongs_to_extension
UNION ALL
SELECT 1, a.name, 'APPLICATION TABLE', p.name IS NOT NULL, p.owner, p.extension
FROM app_tables a LEFT JOIN public_tables p ON p.name = a.name
UNION ALL
SELECT 2, p.name, 'NOT AN APPLICATION TABLE', true, p.owner, p.extension
FROM public_tables p
WHERE p.name NOT IN (SELECT name FROM app_tables)
ORDER BY sort_group, table_name;
