-- Baseline file: B022 of 034    Table: public.stop_feature    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: Features a stop has, with quantity and condition (M:N stop-feature_type, D1).
-- Needs  : B014 (stop), B020 (feature_type)
-- Undo   : undo/UB022__create_stop_feature.sql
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
    IF to_regclass('public.stop_feature') IS NOT NULL THEN
        RAISE EXCEPTION 'Table stop_feature already exists; B022 has nothing to do.';
    END IF;
    FOREACH parent IN ARRAY ARRAY['stop', 'feature_type'] LOOP
        IF to_regclass('public.' || parent) IS NULL THEN
            RAISE EXCEPTION 'Parent table % is missing: run the earlier B files first.', parent;
        END IF;
    END LOOP;
END $$;

-- 2. The table (definition unchanged from the baseline)
-- D1: PK (stop_id, feature_type_id), M:N with attributes
CREATE TABLE stop_feature (
    stop_id           int          NOT NULL,
    feature_type_id   int          NOT NULL,
    quantity          int          NOT NULL DEFAULT 1,
    feature_condition varchar(30)  NULL,
    last_updated      timestamp(0) NOT NULL DEFAULT localtimestamp(0),
    CONSTRAINT pk_stop_feature PRIMARY KEY (stop_id, feature_type_id),
    CONSTRAINT fk_stop_feature_stop FOREIGN KEY (stop_id)
        REFERENCES stop (stop_id) ON DELETE CASCADE,
    CONSTRAINT fk_stop_feature_feature_type FOREIGN KEY (feature_type_id)
        REFERENCES feature_type (feature_type_id),
    CONSTRAINT ck_stop_feature_quantity CHECK (quantity >= 1),
    CONSTRAINT ck_stop_feature_condition CHECK (feature_condition IN ('Good', 'Fair', 'Poor', 'Critical'))
);

-- 3. No log row is written here. The 34 B files together are version 1, and that one
--    row is written by B999__record_baseline.sql after all 34 tables exist.
COMMIT;
