-- Neon dev check N1: where am I connected, and is the migration log there?
-- Safe  : READ-ONLY. One SELECT. It changes nothing.
-- Run   : first, before any other check. Compare the tab title and the host name in the
--         server's Properties > Connection with the dev branch host in the Neon console.
-- Expect: database = neondb, login = your own role, PostgreSQL 18.x,
--         history_table_exists = true.
SELECT current_database()                                    AS database,
       session_user                                          AS login,
       current_setting('server_version')                     AS postgresql_version,
       to_regnamespace('meta') IS NOT NULL                   AS meta_schema_exists,
       to_regclass('meta.schema_history') IS NOT NULL        AS history_table_exists,
       to_regclass('meta.v_migration_history') IS NOT NULL   AS version_2_helpers_installed,
       to_regclass('public.schema_migrations') IS NOT NULL   AS old_schema_migrations_table_exists,
       pg_catalog.has_database_privilege(session_user, current_database(), 'CREATE') AS login_may_create_schemas;
