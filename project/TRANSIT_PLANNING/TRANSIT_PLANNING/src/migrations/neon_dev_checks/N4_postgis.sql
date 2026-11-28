-- Neon dev check N4: is PostGIS installed?
-- Safe  : READ-ONLY. One SELECT on the catalog. It does not call any PostGIS function and
--         does not install or change anything.
-- Expect: status INSTALLED with a version and the schema it lives in, and
--         spatial_ref_sys_present = true with spatial_ref_sys_owned_by_postgis = true.
--         If status is AVAILABLE BUT NOT INSTALLED, the extension exists on the server
--         but was not created in this database.
SELECT w.name                                                        AS extension,
       CASE WHEN e.oid IS NOT NULL THEN 'INSTALLED'
            WHEN a.name IS NOT NULL THEN 'AVAILABLE BUT NOT INSTALLED'
            ELSE 'NOT AVAILABLE' END                                 AS status,
       e.extversion                                                  AS installed_version,
       a.default_version                                             AS version_offered_by_server,
       n.nspname                                                     AS installed_in_schema,
       to_regclass('public.spatial_ref_sys') IS NOT NULL             AS spatial_ref_sys_present,
       EXISTS (SELECT 1 FROM pg_depend d
               WHERE d.classid = 'pg_class'::regclass
                 AND d.objid = to_regclass('public.spatial_ref_sys')
                 AND d.refobjid = e.oid AND d.deptype = 'e')         AS spatial_ref_sys_owned_by_postgis
FROM (VALUES ('postgis')) AS w(name)
LEFT JOIN pg_extension e ON e.extname = w.name
LEFT JOIN pg_namespace n ON n.oid = e.extnamespace
LEFT JOIN pg_available_extensions a ON a.name = w.name;
