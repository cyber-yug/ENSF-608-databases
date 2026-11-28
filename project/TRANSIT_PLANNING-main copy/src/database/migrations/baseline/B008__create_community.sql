-- Baseline file: B008 of 034    Table: public.community    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: City community used for transit-access analysis.
-- Needs  : nothing (no parent tables)
-- Undo   : undo/UB008__create_community.sql
-- Run on : an empty local or test database named neondb, after the earlier B files.
--          Do NOT run on the shared Neon database: its tables already exist and the
--          guard below will stop the script.
BEGIN;

-- 1. Guards: stop before anything is changed if this is the wrong place or the wrong order
DO $$
BEGIN
    IF current_database() <> 'neondb' THEN
        RAISE EXCEPTION 'Wrong database: connect to neondb (currently connected to %).', current_database();
    END IF;
    IF to_regclass('meta.schema_history') IS NULL THEN
        RAISE EXCEPTION 'meta.schema_history is missing: run B000__create_schema_history.sql first.';
    END IF;
    IF (SELECT type FROM meta.schema_history WHERE version = 1 AND success
        ORDER BY installed_rank DESC LIMIT 1) = 'BASELINE' THEN
        RAISE EXCEPTION 'The baseline (version 1) is already applied in this database. Do not run the B files here.';
    END IF;
    IF to_regclass('public.community') IS NOT NULL THEN
        RAISE EXCEPTION 'Table community already exists; B008 has nothing to do.';
    END IF;
END $$;

-- 2. The table (definition unchanged from the baseline)
CREATE TABLE community (
    community_id    int GENERATED ALWAYS AS IDENTITY,
    community_name  varchar(100)  NOT NULL,
    description     varchar(255)  NULL,
    area            numeric(12,2) NULL,
    latitude        numeric(10,7) NOT NULL,
    longitude       numeric(10,7) NOT NULL,
    CONSTRAINT pk_community PRIMARY KEY (community_id),
    CONSTRAINT ck_community_area CHECK (area IS NULL OR area > 0),
    CONSTRAINT ck_community_latitude CHECK (latitude BETWEEN -90 AND 90),
    CONSTRAINT ck_community_longitude CHECK (longitude BETWEEN -180 AND 180)
);

-- 3. No log row is written here. The 34 B files together are version 1, and that one
--    row is written by B999__record_baseline.sql after all 34 tables exist.
COMMIT;
