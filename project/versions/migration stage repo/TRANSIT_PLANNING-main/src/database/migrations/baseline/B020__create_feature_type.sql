-- Baseline file: B020 of 034    Table: public.feature_type    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: Catalogue of features shared by stops, vehicles and findings (normalization D1).
-- Needs  : nothing (no parent tables)
-- Undo   : undo/UB020__create_feature_type.sql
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
    IF to_regclass('public.feature_type') IS NOT NULL THEN
        RAISE EXCEPTION 'Table feature_type already exists; B020 has nothing to do.';
    END IF;
END $$;

-- 2. The table (definition unchanged from the baseline)
-- One catalog shared by stops, vehicles and findings
CREATE TABLE feature_type (
    feature_type_id  int GENERATED ALWAYS AS IDENTITY,
    feature_name     varchar(100) NOT NULL,
    category         varchar(50)  NOT NULL,
    applies_to       varchar(10)  NOT NULL,
    -- V006: derived attribute, calculated on read and never stored (like a non-persisted computed column)
    is_accessibility boolean GENERATED ALWAYS AS (category = 'Accessibility') VIRTUAL,
    CONSTRAINT pk_feature_type PRIMARY KEY (feature_type_id),
    CONSTRAINT uq_feature_type_feature_name UNIQUE (feature_name),
    CONSTRAINT ck_feature_type_category CHECK (category IN ('Accessibility', 'Comfort', 'Safety', 'Information')),
    CONSTRAINT ck_feature_type_applies_to CHECK (applies_to IN ('STOP', 'VEHICLE', 'BOTH'))
);
COMMENT ON COLUMN feature_type.is_accessibility IS
    'Derived (V006): true exactly when category = ''Accessibility''. Read-only; set category instead.';

-- 3. No log row is written here. The 34 B files together are version 1, and that one
--    row is written by B999__record_baseline.sql after all 34 tables exist.
COMMIT;
