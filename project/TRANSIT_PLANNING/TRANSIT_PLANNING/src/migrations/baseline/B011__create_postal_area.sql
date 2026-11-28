-- Baseline file: B011 of 034    Table: public.postal_area    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: City and province of a postal code (normalization D5).
-- Needs  : nothing (no parent tables)
-- Undo   : undo/UB011__create_postal_area.sql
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
    IF to_regclass('public.postal_area') IS NOT NULL THEN
        RAISE EXCEPTION 'Table postal_area already exists; B011 has nothing to do.';
    END IF;
END $$;

-- 2. The table (definition unchanged from the baseline)
-- Normalization D5: postal_code -> city, province
CREATE TABLE postal_area (
    postal_code     varchar(15) NOT NULL,
    city            varchar(50) NOT NULL,
    province        varchar(50) NOT NULL,
    CONSTRAINT pk_postal_area PRIMARY KEY (postal_code),
    -- Canadian format A1A 1A1; the regex operator ~ is case-sensitive, so letters must be upper case
    CONSTRAINT ck_postal_area_postal_code CHECK (postal_code ~ '^[A-Z][0-9][A-Z] [0-9][A-Z][0-9]$'),
    CONSTRAINT ck_postal_area_province CHECK (province IN
        ('AB', 'BC', 'MB', 'NB', 'NL', 'NS', 'NT', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT'))
);

-- 3. No log row is written here. The 34 B files together are version 1, and that one
--    row is written by B999__record_baseline.sql after all 34 tables exist.
COMMIT;
