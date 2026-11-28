-- Baseline file: B000 (support)    Object: schema meta, table meta.schema_history    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: Create the migration log before any table file runs. The log is not one of the
--          34 application tables; it is where version numbers are recorded.
-- Needs  : nothing. This is the first file of a baseline build.
-- Undo   : none on purpose. The log is append-only and is never dropped by a script.
--          To throw away a test build, drop the whole test database instead.
-- Run on : an empty local or test database named neondb. Never on the shared Neon database.
BEGIN;

-- 1. Guards
DO $$
DECLARE
    found text;
BEGIN
    IF current_database() <> 'neondb' THEN
        RAISE EXCEPTION 'Wrong database: connect to neondb (currently connected to %).', current_database();
    END IF;
    IF to_regclass('meta.schema_history') IS NOT NULL THEN
        RAISE EXCEPTION 'meta.schema_history already exists; B000 has nothing to do.';
    END IF;
    -- public must hold no application table yet. Two kinds of table are allowed to be there:
    -- tables that belong to an extension (PostGIS puts spatial_ref_sys in public), and
    -- schema_migrations, the team's earlier infrastructure table.
    SELECT string_agg(c.relname, ', ' ORDER BY c.relname) INTO found
    FROM pg_class c
    JOIN pg_namespace ns ON ns.oid = c.relnamespace
    WHERE ns.nspname = 'public' AND c.relkind = 'r'
      AND c.relname <> 'schema_migrations'
      AND NOT EXISTS (SELECT 1 FROM pg_depend d
                      WHERE d.classid = 'pg_class'::regclass AND d.objid = c.oid AND d.deptype = 'e');
    IF found IS NOT NULL THEN
        RAISE EXCEPTION 'Schema public already contains tables (%); a baseline build needs a database without application tables.', found;
    END IF;
END $$;

-- 2. The log (definition unchanged from the baseline)
CREATE SCHEMA meta;

CREATE TABLE meta.schema_history (
    installed_rank    int GENERATED ALWAYS AS IDENTITY,
    version           int           NOT NULL,
    description       varchar(200)  NOT NULL,
    type              varchar(10)   NOT NULL,
    script            varchar(200)  NOT NULL,
    notes             varchar(1000) NULL,
    installed_by      varchar(128)  NOT NULL DEFAULT current_user,
    installed_on      timestamp(0)  NOT NULL DEFAULT localtimestamp(0),
    execution_time_ms int           NOT NULL,
    success           boolean       NOT NULL,
    CONSTRAINT pk_schema_history PRIMARY KEY (installed_rank),
    CONSTRAINT ck_schema_history_type CHECK (type IN ('BASELINE', 'SQL', 'UNDO'))
);
COMMENT ON TABLE meta.schema_history IS
    'Append-only log of schema migrations (modelled on Flyway''s flyway_schema_history). Not part of the neondb data model.';

COMMIT;
