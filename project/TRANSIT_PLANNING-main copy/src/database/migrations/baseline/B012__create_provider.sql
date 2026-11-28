-- Baseline file: B012 of 034    Table: public.provider    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: Organization that operates routes and owns vehicles.
-- Needs  : B011 (postal_area)
-- Undo   : undo/UB012__create_provider.sql
-- Run on : an empty local or test database named neondb, after the earlier B files.
--          Do NOT run on the shared Neon database: its tables already exist and the
--          guard below will stop the script.
BEGIN;

-- 1. Guards: stop before anything is changed if this is the wrong place or the wrong order
DO $$
DECLARE
    parent text;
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
    IF to_regclass('public.provider') IS NOT NULL THEN
        RAISE EXCEPTION 'Table provider already exists; B012 has nothing to do.';
    END IF;
    FOREACH parent IN ARRAY ARRAY['postal_area'] LOOP
        IF to_regclass('public.' || parent) IS NULL THEN
            RAISE EXCEPTION 'Parent table % is missing: run the earlier B files first.', parent;
        END IF;
    END LOOP;
END $$;

-- 2. The table (definition unchanged from the baseline)
CREATE TABLE provider (
    provider_id     int GENERATED ALWAYS AS IDENTITY,
    provider_name   varchar(100) NOT NULL,
    contact_email   varchar(100) NULL,
    contact_phone   varchar(20)  NULL,
    street          varchar(100) NULL,
    postal_code     varchar(15)  NULL,
    CONSTRAINT pk_provider PRIMARY KEY (provider_id),
    CONSTRAINT fk_provider_postal_area FOREIGN KEY (postal_code)
        REFERENCES postal_area (postal_code),
    CONSTRAINT ck_provider_contact_email CHECK (contact_email IS NULL OR contact_email LIKE '%_@_%._%')
);

-- 3. No log row is written here. The 34 B files together are version 1, and that one
--    row is written by B999__record_baseline.sql after all 34 tables exist.
COMMIT;
